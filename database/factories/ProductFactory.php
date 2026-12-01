<?php

namespace Database\Factories;

use App\Models\Product;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Product>
 */
class ProductFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'name' => ucfirst($this->faker->words(3, true)),
            'sku' => strtoupper($this->faker->bothify('???-#####')),
            'price' => $this->faker->randomFloat(2, 1, 999),
            'stock' => $this->faker->numberBetween(0, 1000),
            'category' => $this->faker->randomElement(Product::CATEGORIES),
            'description' => $this->faker->optional(0.8)->paragraph(),
        ];
    }
}
