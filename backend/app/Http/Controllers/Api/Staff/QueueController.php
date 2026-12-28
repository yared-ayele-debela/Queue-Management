<?php

namespace App\Http\Controllers\Api\Staff;

use App\Http\Controllers\Controller;
use App\Http\Requests\Staff\StoreQueueRequest;
use App\Http\Requests\Staff\UpdateQueueRequest;
use App\Http\Resources\StaffQueueResource;
use App\Models\Queue;
use App\Services\QueueBroadcaster;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class QueueController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        Gate::authorize('viewAny', Queue::class);

        $queues = Queue::query()
            ->forShop($request->user()->shop_id)
            ->orderBy('id')
            ->get();

        return response()->json([
            'queues' => StaffQueueResource::collection($queues),
        ]);
    }

    public function store(StoreQueueRequest $request): JsonResponse
    {
        Gate::authorize('create', Queue::class);

        $validated = $request->validated();

        $queue = Queue::create([
            'shop_id' => $request->user()->shop_id,
            'name' => trim($validated['name']),
            'is_active' => $validated['is_active'] ?? true,
        ]);

        app(QueueBroadcaster::class)->broadcastShopChange($queue->shop_id, $queue->id, 'queue_created');

        return response()->json([
            'queue' => new StaffQueueResource($queue),
        ], 201);
    }

    public function update(UpdateQueueRequest $request, Queue $queue): JsonResponse
    {
        Gate::authorize('update', $queue);

        $validated = $request->validated();
        if (array_key_exists('name', $validated)) {
            $validated['name'] = trim($validated['name']);
        }

        $queue->update($validated);
        app(QueueBroadcaster::class)->broadcastShopChange($queue->shop_id, $queue->id, 'queue_updated');

        return response()->json([
            'queue' => new StaffQueueResource($queue->fresh()),
        ]);
    }

    public function destroy(Queue $queue): JsonResponse
    {
        Gate::authorize('delete', $queue);

        if ($queue->tickets()->active()->exists()) {
            return response()->json([
                'message' => 'Cannot delete a queue while it has active tickets. Pause it or clear active tickets first.',
            ], 422);
        }

        $shopId = $queue->shop_id;
        $queueId = $queue->id;
        $queue->delete();
        app(QueueBroadcaster::class)->broadcastShopChange($shopId, $queueId, 'queue_deleted');

        return response()->json([
            'message' => 'Queue deleted.',
        ]);
    }
}
