<?php

namespace App\Console\Commands;

use App\Models\Bounty;
use Cloudinary\Cloudinary;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Storage;
use Throwable;

class MigrateBountyImagesToCloudinary extends Command
{
    protected $signature = 'bounty:migrate-images {--apply : Upload images and update campaign image_path values in the database}';

    protected $description = 'Migrate existing local campaign images to Cloudinary';

    public function handle(): int
    {
        $bounties = Bounty::query()
            ->whereNotNull('image_path')
            ->orderBy('id')
            ->get();

        $pending = $bounties->filter(function (Bounty $bounty): bool {
            $path = trim((string) $bounty->image_path);

            return $path !== '' && !preg_match('~^https?://~i', $path);
        });

        if ($pending->isEmpty()) {
            $this->info('Tidak ada gambar campaign lokal yang perlu dimigrasikan.');
            return self::SUCCESS;
        }

        $apply = (bool) $this->option('apply');
        $cloudinary = null;

        if ($apply) {
            $cloudName = config('cloudinary.cloud_name');
            $apiKey = config('cloudinary.api_key');
            $apiSecret = config('cloudinary.api_secret');

            if (!$cloudName || !$apiKey || !$apiSecret) {
                $this->error('Konfigurasi CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, dan CLOUDINARY_API_SECRET belum lengkap.');
                return self::FAILURE;
            }

            $cloudinary = new Cloudinary([
                'cloud' => [
                    'cloud_name' => $cloudName,
                    'api_key' => $apiKey,
                    'api_secret' => $apiSecret,
                ],
                'url' => [
                    'secure' => true,
                ],
            ]);
        }

        $uploaded = 0;
        $missing = 0;
        $failed = 0;
        $processedPaths = [];

        $this->info($apply
            ? 'Mode APPLY: gambar akan diunggah dan database akan diperbarui.'
            : 'Mode DRY RUN: belum ada file yang diunggah atau database yang diubah.'
        );

        foreach ($pending as $bounty) {
            $storedPath = trim((string) $bounty->image_path);

            if (isset($processedPaths[$storedPath])) {
                continue;
            }
            $processedPaths[$storedPath] = true;

            $localFile = $this->resolveLocalFile($storedPath);

            if (!$localFile) {
                $this->warn("File tidak ditemukan untuk campaign #{$bounty->id}: {$storedPath}");
                $missing++;
                continue;
            }

            if (!$apply) {
                $this->line("Siap dimigrasikan: campaign #{$bounty->id} — {$storedPath}");
                $uploaded++;
                continue;
            }

            try {
                $publicId = 'legacy-' . substr(hash('sha256', $localFile['relative']), 0, 32);

                $result = $cloudinary->uploadApi()->upload(
                    $localFile['absolute'],
                    [
                        'folder' => 'campaigns',
                        'public_id' => $publicId,
                        'resource_type' => 'image',
                        'overwrite' => true,
                        'unique_filename' => false,
                    ]
                );

                $secureUrl = $result['secure_url'] ?? null;

                if (!is_string($secureUrl) || $secureUrl === '') {
                    throw new \RuntimeException('Cloudinary tidak mengembalikan secure_url.');
                }

                Bounty::query()
                    ->where('image_path', $storedPath)
                    ->update(['image_path' => $secureUrl]);

                $this->info("Berhasil: campaign #{$bounty->id} — {$secureUrl}");
                $uploaded++;
            } catch (Throwable $e) {
                report($e);
                $this->error("Gagal campaign #{$bounty->id} ({$storedPath}): {$e->getMessage()}");
                $failed++;
            }
        }

        $this->newLine();
        $this->table(
            ['Status', 'Jumlah'],
            [
                ['Berhasil / siap dimigrasikan', $uploaded],
                ['File lokal tidak ditemukan', $missing],
                ['Upload gagal', $failed],
            ]
        );

        if (!$apply) {
            $this->comment('Jika daftar file sudah benar, jalankan ulang dengan opsi --apply untuk memulai migrasi.');
        }

        return ($missing > 0 || $failed > 0) ? self::FAILURE : self::SUCCESS;
    }

    /**
     * Resolve legacy image paths from Laravel's public disk or public directory.
     *
     * Supports paths such as:
     * - bounty-images/example.jpg
     * - storage/bounty-images/example.jpg
     * - public/storage/bounty-images/example.jpg
     * - public/bounty-images/example.jpg
     */
    private function resolveLocalFile(string $storedPath): ?array
    {
        $path = str_replace('\\', '/', trim($storedPath));
        $path = preg_replace('~^/?(?:public/)?storage/~i', '', $path);
        $path = preg_replace('~^/?public/~i', '', $path);
        $path = ltrim($path, '/');

        if ($path === '' || in_array('..', explode('/', $path), true)) {
            return null;
        }

        $candidates = [
            Storage::disk('public')->path($path),
            public_path('storage/' . $path),
            public_path($path),
        ];

        foreach (array_unique($candidates) as $candidate) {
            $absolutePath = realpath($candidate);

            if ($absolutePath && is_file($absolutePath) && is_readable($absolutePath)) {
                return [
                    'absolute' => $absolutePath,
                    'relative' => $path,
                ];
            }
        }

        return null;
    }
}
