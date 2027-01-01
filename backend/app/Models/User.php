<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'name',
        'phone',
        'phone_verified_at',
        'role',
        'password',
    ];

    protected $hidden = [
        'password',
        'remember_token', 'google_id',
    ];

    protected function casts(): array
    {
        return [
            'phone_verified_at' => 'datetime',
            'needs_password' => 'boolean', 'two_factor'=>'boolean', 'preferences'=>'array',
            'password' => 'hashed',
        ];
    }

    public function books()
    {
        return $this->hasMany(Book::class, 'owner_id');
    }

    public function orders()
    {
        return $this->hasMany(Order::class, 'borrower_id');
    }
}
