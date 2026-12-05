<?php

namespace App\Services;

use App\Models\Delivery;
use Illuminate\Filesystem\FilesystemAdapter;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Firmas y fotos de entrega. Se guardan en un disco privado (storage/app/private por defecto):
 * nunca quedan en una URL pública; el supervisor las ve con enlaces firmados que vencen.
 */
class EvidenceStorage
{
    public function store(UploadedFile $file, Delivery $delivery, string $kind): string
    {
        $ext = strtolower($file->guessExtension() ?: $file->getClientOriginalExtension() ?: 'bin');
        $dir = sprintf('evidencias/%s/%d', now()->format('Y/m'), $delivery->id);
        $path = $this->disk()->putFileAs($dir, $file, $kind.'-'.Str::uuid().'.'.$ext);

        if ($path === false) {
            throw new RuntimeException('No se pudo guardar el archivo de evidencia.');
        }

        return $path;
    }

    /** @param array<int, string|null> $paths */
    public function delete(array $paths): void
    {
        $paths = array_values(array_filter($paths));
        if ($paths) {
            $this->disk()->delete($paths);
        }
    }

    public function url(?string $path): ?string
    {
        if (! $path) {
            return null;
        }

        return URL::temporarySignedRoute(
            'evidence.show',
            now()->addMinutes(config('routepulse.evidence_url_minutes')),
            ['path' => $path],
        );
    }

    public function disk(): FilesystemAdapter
    {
        return Storage::disk(config('routepulse.evidence_disk'));
    }
}
