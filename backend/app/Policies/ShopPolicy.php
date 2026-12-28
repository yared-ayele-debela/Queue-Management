<?php

namespace App\Policies;

use App\Models\Shop;
use App\Models\User;

class ShopPolicy
{
    public function view(User $user, Shop $shop): bool
    {
        return $user->shop_id !== null && $user->shop_id === $shop->id;
    }

    public function update(User $user, Shop $shop): bool
    {
        return $user->shop_id !== null && $user->shop_id === $shop->id && $user->isOwner();
    }
}
