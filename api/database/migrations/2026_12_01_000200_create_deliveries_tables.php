<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('deliveries', function (Blueprint $table) {
            $table->id();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->date('route_date');
            $table->unsignedSmallInteger('sequence')->default(0);
            $table->string('tracking_code', 40)->unique();
            $table->string('status', 20)->default('pending')->index();

            $table->string('customer_name', 150);
            $table->string('customer_phone', 30)->nullable();
            $table->string('customer_document', 20)->nullable();

            $table->string('address_line', 255);
            $table->string('address_district', 120)->nullable();
            $table->string('address_reference', 255)->nullable();
            $table->decimal('lat', 10, 7)->nullable();
            $table->decimal('lng', 10, 7)->nullable();

            // Monto a cobrar contra entrega; null si ya está pagado.
            $table->decimal('cod_amount', 10, 2)->nullable();
            $table->text('notes')->nullable();
            $table->dateTime('window_start')->nullable();
            $table->dateTime('window_end')->nullable();
            $table->dateTime('delivered_at')->nullable();
            $table->timestamps();

            $table->index(['driver_id', 'route_date', 'sequence']);
        });

        Schema::create('delivery_packages', function (Blueprint $table) {
            $table->id();
            $table->foreignId('delivery_id')->constrained()->cascadeOnDelete();
            $table->string('code', 120)->index();
            $table->string('description', 255)->nullable();
            $table->timestamps();

            $table->unique(['delivery_id', 'code']);
        });

        // Prueba de entrega: una por entrega (la firma y la foto viven en el disco privado).
        Schema::create('delivery_proofs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('delivery_id')->unique()->constrained()->cascadeOnDelete();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('received_by', 120);
            $table->string('receiver_document', 20)->nullable();
            $table->text('notes')->nullable();
            $table->decimal('collected_amount', 10, 2)->nullable();
            $table->decimal('lat', 10, 7)->nullable();
            $table->decimal('lng', 10, 7)->nullable();
            // Hora real en que se firmó en el teléfono (puede llegar horas después si no había señal).
            $table->dateTime('completed_at');
            $table->string('signature_path', 255);
            $table->string('photo_path', 255)->nullable();
            $table->timestamps();
        });

        Schema::create('delivery_incidents', function (Blueprint $table) {
            $table->id();
            $table->foreignId('delivery_id')->constrained()->cascadeOnDelete();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('reason', 30);
            $table->text('notes')->nullable();
            $table->decimal('lat', 10, 7)->nullable();
            $table->decimal('lng', 10, 7)->nullable();
            $table->dateTime('reported_at');
            $table->string('photo_path', 255)->nullable();
            $table->timestamps();
        });

        Schema::create('package_scans', function (Blueprint $table) {
            $table->id();
            $table->foreignId('delivery_id')->constrained()->cascadeOnDelete();
            $table->foreignId('driver_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('code', 120);
            $table->decimal('lat', 10, 7)->nullable();
            $table->decimal('lng', 10, 7)->nullable();
            $table->dateTime('scanned_at');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('package_scans');
        Schema::dropIfExists('delivery_incidents');
        Schema::dropIfExists('delivery_proofs');
        Schema::dropIfExists('delivery_packages');
        Schema::dropIfExists('deliveries');
    }
};
