<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DeliveryProof extends Model
{
    protected $fillable = [
        'delivery_id',
        'driver_id',
        'received_by',
        'receiver_document',
        'notes',
        'collected_amount',
        'lat',
        'lng',
        'completed_at',
        'signature_path',
        'photo_path',
    ];

    protected function casts(): array
    {
        return [
            'collected_amount' => 'float',
            'lat' => 'float',
            'lng' => 'float',
            'completed_at' => 'datetime',
        ];
    }

    public function delivery(): BelongsTo
    {
        return $this->belongsTo(Delivery::class);
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'driver_id');
    }
}
