<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Book extends Model
{
    protected $fillable = [
    'owner_id', 'isbn',
    'category_id',
    'title',
    'author',
    'quantity',
    'price',
    'description',
];

public function category() { return $this->belongsTo(Category::class); }
public function owner() { return $this->belongsTo(User::class, 'owner_id'); }
}
