<?php

namespace App\Models;

use Database\Factories\ProductFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Product extends Model
{
    /** @use HasFactory<ProductFactory> */
    use HasFactory;

    /**
     * The allowed product categories.
     *
     * @var list<string>
     */
    public const CATEGORIES = [
        'electronics',
        'books',
        'clothing',
        'home',
        'sports',
        'toys',
        'food',
        'health',
    ];

    /**
     * The attributes that are mass assignable.
     *
     * @var list<string>
     */
    protected $fillable = [
        'name',
        'sku',
        'price',
        'stock',
        'category',
        'description',
    ];

    /**
     * Default attribute values, so a freshly created product always
     * serializes with the full key set (description may be omitted in input).
     *
     * @var array<string, mixed>
     */
    protected $attributes = [
        'description' => null,
    ];

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'price' => 'decimal:2',
            'stock' => 'integer',
        ];
    }
}
