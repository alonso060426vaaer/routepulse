<?php

namespace App\Models;

use App\Enums\DeliveryStatus;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Delivery extends Model
{
    use HasFactory;

    protected $fillable = [
        'driver_id',
        'route_date',
        'sequence',
        'tracking_code',
        'status',
        'customer_name',
        'customer_phone',
        'customer_document',
        'address_line',
        'address_district',
        'address_reference',
        'lat',
        'lng',
        'cod_amount',
        'notes',
        'window_start',
        'window_end',
        'delivered_at',
    ];

    protected $attributes = [
        'status' => 'pending',
    ];

    protected function casts(): array
    {
        return [
            'route_date' => 'date:Y-m-d',
            'sequence' => 'integer',
            'status' => DeliveryStatus::class,
            'lat' => 'float',
            'lng' => 'float',
            'cod_amount' => 'float',
            'window_start' => 'datetime',
            'window_end' => 'datetime',
            'delivered_at' => 'datetime',
        ];
    }

    public function driver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'driver_id');
    }

    public function packages(): HasMany
    {
        return $this->hasMany(DeliveryPackage::class)->orderBy('id');
    }

    public function proof(): HasOne
    {
        return $this->hasOne(DeliveryProof::class);
    }

    public function incidents(): HasMany
    {
        return $this->hasMany(DeliveryIncident::class)->latest('reported_at');
    }

    public function scans(): HasMany
    {
        return $this->hasMany(PackageScan::class)->latest('scanned_at');
    }

    public function scopeForDriver(Builder $query, int $driverId): void
    {
        $query->where('driver_id', $driverId);
    }

    public function scopeOnDate(Builder $query, string $date): void
    {
        $query->whereDate('route_date', $date);
    }

    /** ¿El código leído es la guía o uno de los bultos de esta entrega? (sin distinguir mayúsculas) */
    public function matchesCode(string $code): bool
    {
        $code = mb_strtoupper(trim($code));
        if (mb_strtoupper($this->tracking_code) === $code) {
            return true;
        }

        return $this->packages->contains(fn (DeliveryPackage $p) => mb_strtoupper($p->code) === $code);
    }

    /** Pagar contra entrega: hay que cobrar algo al entregar. */
    public function isCashOnDelivery(): bool
    {
        return $this->cod_amount !== null && $this->cod_amount > 0;
    }
}
