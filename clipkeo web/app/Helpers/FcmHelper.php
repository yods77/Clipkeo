<?php

namespace App\Helpers;

use Google\Client as GoogleClient;
use Illuminate\Support\Facades\Log;

class FcmHelper
{
    /**
     * Send an Android push notification through Firebase Cloud Messaging HTTP v1.
     *
     * @return object|false The decoded FCM success response, or false on failure.
     */
    public static function sendToUser($user, $title, $body, $data = [])
    {
        if (!$user || empty($user->fcm_token)) {
            Log::warning('FCM: Gagal kirim. User/Token kosong.');
            return false;
        }

        $credentialsPath = storage_path('app/firebase_credentials.json');
        if (!is_file($credentialsPath)) {
            Log::error('FCM: File JSON credential hilang di storage/app/.');
            return false;
        }

        try {
            $jsonContent = file_get_contents($credentialsPath);
            if (!is_string($jsonContent)) {
                Log::error('FCM: File credential tidak dapat dibaca.');
                return false;
            }

            $jsonData = json_decode($jsonContent, true);
            $projectId = $jsonData['project_id'] ?? null;
            if (!is_string($projectId) || $projectId === '') {
                Log::error('FCM: Project ID tidak ditemukan di file credential.');
                return false;
            }

            $client = new GoogleClient();
            $client->setAuthConfig($credentialsPath);
            $client->addScope('https://www.googleapis.com/auth/firebase.messaging');

            $tokenResponse = $client->fetchAccessTokenWithAssertion();
            $accessToken = $tokenResponse['access_token'] ?? null;
            if (!is_string($accessToken) || $accessToken === '') {
                Log::error('FCM: Google access token tidak berhasil diperoleh.', [
                    'error' => $tokenResponse['error'] ?? 'unknown',
                ]);
                return false;
            }

            $stringData = array_map(
                static fn ($value) => (string) $value,
                $data
            );

            $payload = [
                'message' => [
                    'token' => $user->fcm_token,
                    'notification' => [
                        'title' => $title,
                        'body' => $body,
                    ],
                    'data' => $stringData,
                    'android' => [
                        'priority' => 'high',
                        'notification' => [
                            'default_sound' => true,
                            'default_vibrate_timings' => true,
                            'visibility' => 'public',
                        ],
                    ],
                ],
            ];

            $url = "https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send";
            $ch = curl_init($url);

            if ($ch === false) {
                throw new \RuntimeException('Tidak dapat menginisialisasi koneksi FCM.');
            }

            curl_setopt_array($ch, [
                CURLOPT_POST => true,
                CURLOPT_HTTPHEADER => [
                    'Authorization: Bearer ' . $accessToken,
                    'Content-Type: application/json',
                ],
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_POSTFIELDS => json_encode($payload, JSON_THROW_ON_ERROR),
                CURLOPT_CONNECTTIMEOUT => 10,
                CURLOPT_TIMEOUT => 20,
            ]);

            $result = curl_exec($ch);
            $curlError = curl_error($ch);
            $httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            curl_close($ch);

            if ($result === false) {
                throw new \RuntimeException($curlError ?: 'Permintaan FCM gagal.');
            }

            $decoded = json_decode($result);
            if (
                $httpCode < 200 ||
                $httpCode >= 300 ||
                !is_object($decoded) ||
                empty($decoded->name) ||
                isset($decoded->error)
            ) {
                Log::warning('FCM: Firebase menolak pengiriman notifikasi.', [
                    'user_id' => $user->id ?? null,
                    'http_status' => $httpCode,
                    'error_status' => $decoded->error->status ?? null,
                ]);

                return false;
            }

            Log::info('FCM: Notifikasi diterima Firebase.', [
                'user_id' => $user->id ?? null,
                'http_status' => $httpCode,
            ]);

            return $decoded;
        } catch (\Throwable $exception) {
            Log::error('FCM Helper Error: ' . $exception->getMessage(), [
                'user_id' => $user->id ?? null,
                'exception' => get_class($exception),
            ]);

            return false;
        }
    }
}
