<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class PayoutMethod extends Model
{
    use HasFactory;

    // Production bank records are stored in user_payment_methods.
    protected $table = 'user_payment_methods';

    // Pastikan user_id ada di sini
    protected $fillable = [
        'user_id',
        'bank_name',
        'account_number',
        'account_name',
        'is_primary'
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
