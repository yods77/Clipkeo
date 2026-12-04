<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;

class PayoutMethodController extends Controller
{
    public function index(Request $request)
    {
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthenticated.',
            ], 401);
        }

        $methods = $user->payoutMethods()
            ->orderByDesc('is_primary')
            ->orderByDesc('id')
            ->get([
                'id',
                'user_id',
                'bank_name',
                'account_number',
                'account_name',
                'is_primary',
            ]);

        return response()->json([
            'success' => true,
            'data' => $methods,
        ]);
    }
}
