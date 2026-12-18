<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Firebase\JWT\JWT;
use Firebase\JWT\Key;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;
use Throwable;

class JwtAuth
{
    public function handle(Request $request, Closure $next): Response
    {
        $token = $request->bearerToken();
        if (! $token) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthenticated (JWT token tidak ditemukan).',
            ], 401);
        }

        try {
            $secret = (string) config('app.key');
            $payload = JWT::decode($token, new Key($secret, 'HS256'));
            $userId = $payload->sub ?? null;

            $user = $userId ? User::find($userId) : null;
            if (! $user) {
                return response()->json([
                    'success' => false,
                    'message' => 'User tidak ditemukan.',
                ], 401);
            }

            $request->setUserResolver(fn () => $user);
        } catch (Throwable $e) {
            return response()->json([
                'success' => false,
                'message' => 'Token JWT tidak valid atau kedaluwarsa.',
            ], 401);
        }

        return $next($request);
    }
}
