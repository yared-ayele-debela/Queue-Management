<?php

namespace App\Policies;

use App\Models\Queue;
use App\Models\User;

class QueuePolicy
{
    public function viewAny(User $user): bool
    {
        return $user->shop_id !== null;
    }

    public function view(User $user, Queue $queue): bool
    {
        return $user->shop_id !== null && $user->shop_id === $queue->shop_id;
    }

    public function create(User $user): bool
    {
        return $user->shop_id !== null;
    }

    public function update(User $user, Queue $queue): bool
    {
        return $user->shop_id !== null && $user->shop_id === $queue->shop_id;
    }

    public function delete(User $user, Queue $queue): bool
    {
        return $user->shop_id !== null && $user->shop_id === $queue->shop_id;
    }
}
