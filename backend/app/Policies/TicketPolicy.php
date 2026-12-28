<?php

namespace App\Policies;

use App\Models\Ticket;
use App\Models\User;

class TicketPolicy
{
    public function viewAny(User $user): bool
    {
        return $user->shop_id !== null;
    }

    public function view(User $user, Ticket $ticket): bool
    {
        return $user->shop_id !== null && $user->shop_id === $ticket->shop_id;
    }

    public function create(User $user): bool
    {
        return $user->shop_id !== null;
    }

    public function update(User $user, Ticket $ticket): bool
    {
        return $user->shop_id !== null && $user->shop_id === $ticket->shop_id;
    }

    public function delete(User $user, Ticket $ticket): bool
    {
        return $user->shop_id !== null && $user->shop_id === $ticket->shop_id;
    }
}
