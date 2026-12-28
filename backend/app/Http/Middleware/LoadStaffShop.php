<?php

namespace App\Http\Middleware;

use App\Models\Shop;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class LoadStaffShop
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if (! $user || ! $user->shop_id) {
            return response()->json([
                'message' => 'No shop is associated with this staff account.',
            ], 403);
        }

        $shop = Shop::find($user->shop_id);

        if (! $shop) {
            return response()->json([
                'message' => 'Associated shop not found.',
            ], 403);
        }

        $user->setRelation('shop', $shop);
        $request->attributes->set('shop', $shop);

        return $next($request);
    }
}
