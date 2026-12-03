<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CampaignBatch extends Model
{
    use HasFactory;

    protected $fillable = [
        'batch_code',
        'publisher_id',
        'created_by_admin_id',
        'campaign_count',
        'total_budget',
        'currency',
    ];

    protected $casts = [
        'campaign_count' => 'integer',
        'total_budget' => 'decimal:2',
    ];

    public function publisher()
    {
        return $this->belongsTo(User::class, 'publisher_id');
    }

    public function creator()
    {
        return $this->belongsTo(User::class, 'created_by_admin_id');
    }

    public function bounties()
    {
        return $this->hasMany(Bounty::class, 'campaign_batch_id');
    }
}
