<?php

namespace App\Enums;

enum ShopType: string
{
    case Barbershop = 'barbershop';
    case Clinic = 'clinic';
    case Government = 'government';
    case Restaurant = 'restaurant';
    case Other = 'other';
}
