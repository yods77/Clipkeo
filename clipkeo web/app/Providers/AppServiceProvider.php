<?php

namespace App\Providers;

use App\Models\Bounty;
use App\Models\Submission;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\View;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // These counters are only needed by the shared navigation and only
        // visible to administrators. Avoid running the same database queries
        // for every nested Blade view rendered by the application.
        View::composer('layouts.navigation', function ($view) {
            $user = auth()->user();

            $monitorCount = 0;
            $pendingBountyCount = 0;

            if ($user && $user->role === 'admin') {
                // Use the file cache explicitly: the default cache store is
                // database-backed in production, which would add more DB load.
                $cache = Cache::store('file');

                $monitorCount = $cache->remember(
                    'admin.navigation.monitor_count',
                    now()->addSeconds(60),
                    fn () => Submission::where('status', 'pending')
                        ->where('created_at', '<', now()->subMinutes(5))
                        ->count()
                );

                $pendingBountyCount = $cache->remember(
                    'admin.navigation.pending_bounty_count',
                    now()->addSeconds(60),
                    fn () => Bounty::where('status', 'pending_review')->count()
                );
            }

            $view->with([
                'monitorCount' => $monitorCount,
                'pendingBountyCount' => $pendingBountyCount,
            ]);
        });
    }
}
