<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\MassPrunable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TrackingPoint extends Model
{
    use MassPrunable;

    const UPDATED_AT = null;

    protected $fillable = ['driver_id', 'lat', 'lng', 'accuracy', 'speed', 'heading', 'recorded_at'];

    protected function casts(): array
    {
        return [
            'lat' => 'float',
            'lng' => 'float',
            'accuracy' => 'float',
            'speed' => 'float',
            'heading' => 'float',
            'recorded_at' => 'datetime',
        ];
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'driver_id');
    }

    public function prunable(): Builder
    {
        return static::query()->where('recorded_at', '<', now()->subDays(config('routepulse.tracking_days')));
    }
}
