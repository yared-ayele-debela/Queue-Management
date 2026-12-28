<?php

namespace App\Http\Controllers\Api\Staff;

use App\Http\Controllers\Controller;
use App\Http\Requests\Staff\StoreServiceRequest;
use App\Http\Requests\Staff\UpdateServiceRequest;
use App\Http\Resources\StaffServiceResource;
use App\Models\Service;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class ServiceController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        Gate::authorize('viewAny', Service::class);

        $services = Service::query()
            ->forShop($request->user()->shop_id)
            ->orderBy('id')
            ->get();

        return response()->json([
            'services' => StaffServiceResource::collection($services),
        ]);
    }

    public function store(StoreServiceRequest $request): JsonResponse
    {
        Gate::authorize('create', Service::class);

        $validated = $request->validated();

        $service = Service::create([
            'shop_id' => $request->user()->shop_id,
            'name' => trim($validated['name']),
            'avg_duration_minutes' => (int) $validated['avg_duration_minutes'],
            'is_active' => $validated['is_active'] ?? true,
        ]);

        return response()->json([
            'service' => new StaffServiceResource($service),
        ], 201);
    }

    public function update(UpdateServiceRequest $request, Service $service): JsonResponse
    {
        Gate::authorize('update', $service);

        $validated = $request->validated();
        if (array_key_exists('name', $validated)) {
            $validated['name'] = trim($validated['name']);
        }

        $service->update($validated);

        return response()->json([
            'service' => new StaffServiceResource($service->fresh()),
        ]);
    }

    public function destroy(Service $service): JsonResponse
    {
        Gate::authorize('delete', $service);

        $service->delete();

        return response()->json([
            'message' => 'Service deleted.',
        ]);
    }
}
