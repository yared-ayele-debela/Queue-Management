<?php

use App\Models\User;
use Illuminate\Support\Facades\Broadcast;

Broadcast::channel('shop.{shopId}', function (User $user, int|string $shopId): bool {
    return $user->shop_id !== null && (int) $user->shop_id === (int) $shopId;
});
