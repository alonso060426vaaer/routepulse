<?php

namespace App\Models;

use App\Enums\IncidentReason;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DeliveryIncident extends Model
{
    protected $fillable = ['delivery_id', 'driver_id', 'reason', 'notes', 'lat', 'lng', 'reported_at', 'photo_path'];

    protected function casts(): array
    {
        return [
            'reason' => IncidentReason::class,
            'lat' => 'float',
            'lng' => 'float',
            'reported_at' => 'datetime',
        ];
    }

    public function delivery(): BelongsTo
    {
        return $this->belongsTo(Delivery::class);
    }
}
