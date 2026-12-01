<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Order extends Model
{
    use HasFactory;

    protected $fillable = [
        'borrower_id',
        'delivery_address',
        'payment_info',
        'inventory_deducted',
        'status',
        'payment_status',
    ];

    protected $hidden = ['inventory_deducted'];

    protected $casts = ['inventory_deducted' => 'boolean'];

    public function borrower()
    {
        return $this->belongsTo(User::class, 'borrower_id');
    }

    public function items()
    {
        return $this->hasMany(OrderItem::class);
    }
}