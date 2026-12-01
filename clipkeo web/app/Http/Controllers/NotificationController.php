<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Submission;
use App\Models\Bounty;
use App\Models\Deposit;
use App\Models\WithdrawalRequest;

class NotificationController extends Controller
{
    /*
    |--------------------------------------------------------------------------
    | BUKA NOTIFIKASI & REDIRECT (PENGARAH JALAN)
    |--------------------------------------------------------------------------
    | Fungsi ini menangani logika ketika user mengklik salah satu notifikasi.
    | Alurnya:
    | 1. Cari notifikasi berdasarkan ID.
    | 2. Tandai sebagai 'Sudah Dibaca' (Mark as Read).
    | 3. Cek Tipe Notifikasi (Switch Case).
    | 4. Redirect ke halaman detail yang sesuai.
    */
    public function open($id)
    {
        // 1. Ambil Notifikasi milik User yang sedang login
        $notification = auth()->user()->notifications()->findOrFail($id);

        // 2. Tandai Sudah Dibaca
        $notification->markAsRead();

        // 3. Ambil Data Penting dari dalam JSON Notifikasi
        $type = $notification->data['type'] ?? null;
        $dataId = $notification->data['data_id'] ?? null;

        // 4. Logika Redirect Berdasarkan Tipe Notifikasi
        switch ($type) {

            // PUBLISHER: Ada pelamar baru
            case 'submission_in_review':
                $submission = Submission::find($dataId);
                if ($submission) {
                    return redirect()->route('bounties.submissions', $submission->bounty_id)
                        ->with('highlight_submission', $submission->id);
                }
                break;

            // CLIPPER: Status submission berubah
            case 'submission_approved':
            case 'submission_rejected':
            case 'submission_created':
                return redirect()->route('submissions.my');

            // CLIPPER: Pengingat campaign yang masih aktif
            case 'campaign_reminder':
                if ($dataId && Bounty::whereKey($dataId)->where('status', 'active')->exists()) {
                    return redirect()->route('bounties.show', $dataId);
                }
                return redirect()->route('bounties.index');

            // PUBLISHER: Status campaign
            case 'bounty_pending_review':
            case 'campaign_approved':
            case 'campaign_rejected':
            case 'bounty_created':
                return redirect()->route('dashboard');

            // KEUANGAN: Deposit
            case 'deposit_success':
                return redirect()->route('wallet.index', [
                    'search' => $notification->data['reference_id'] ?? '',
                    'type' => 'deposit',
                ]);

            case 'deposit':
            case 'withdrawal':
                return redirect()->route('wallet.index');
        }

        return redirect()->route('dashboard');
    }

    /*
    |--------------------------------------------------------------------------
    | TANDAI SEMUA DIBACA (READ ALL)
    |--------------------------------------------------------------------------
    */
    public function readAll()
    {
        auth()->user()->unreadNotifications->markAsRead();

        return back()->with('success', 'Semua notifikasi ditandai sudah dibaca.');
    }
}
