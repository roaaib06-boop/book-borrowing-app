<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Category extends Model
{
    use HasFactory;

    protected $fillable = [
        'name','name_ar','name_en','description_ar','description_en','owner_id',
    ];

    public function books()
    {
        return $this->hasMany(Book::class);
    }
}