<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\EvidenceStorage;
use Symfony\Component\HttpFoundation\StreamedResponse;

/** Sirve una firma o foto. Solo con un enlace firmado y vigente (lo arma SupervisorDeliveryResource). */
class EvidenceController extends Controller
{
    public function __invoke(EvidenceStorage $evidence, string $path): StreamedResponse
    {
        abort_if(! str_starts_with($path, 'evidencias/') || str_contains($path, '..'), 404);
        abort_unless($evidence->disk()->exists($path), 404);

        return $evidence->disk()->response($path, null, [
            'Cache-Control' => 'private, max-age=600',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
