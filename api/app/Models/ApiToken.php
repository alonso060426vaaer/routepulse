<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\MassPrunable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/** Un JWT emitido. Su id es el claim "jti" del token. */
class ApiToken extends Model
{
    use HasUuids, MassPrunable;

    protected $fillable = ['user_id', 'device_name', 'ip_address', 'expires_at', 'last_used_at', 'revoked_at'];

    protected function casts(): array
    {
        return [
            'expires_at' => 'datetime',
            'last_used_at' => 'datetime',
            'revoked_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function isUsable(): bool
    {
        return $this->revoked_at === null && $this->expires_at->isFuture();
    }

    /** Vencidos o revocados hace más de un mes ya no sirven ni para auditoría inmediata. */
    public function prunable(): Builder
    {
        $limit = now()->subDays(30);

        return static::query()
            ->where('expires_at', '<', $limit)
            ->orWhere('revoked_at', '<', $limit);
    }
}
