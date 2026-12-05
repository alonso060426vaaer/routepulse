<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\MassPrunable;
use Illuminate\Database\Eloquent\Model;

class IdempotencyKey extends Model
{
    use MassPrunable;

    const UPDATED_AT = null;

    protected $fillable = ['user_id', 'key', 'method', 'path', 'status_code', 'response'];

    public function prunable(): Builder
    {
        return static::query()->where('created_at', '<', now()->subDays(config('routepulse.idempotency_days')));
    }
}
