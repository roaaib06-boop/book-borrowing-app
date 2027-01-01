<?php

namespace App\Services;

class CatalogSearch
{
    public static function normalize(?string $s): string
    {
        $s=mb_strtolower(trim($s??''));
        $s=preg_replace('/[\x{0640}\x{064B}-\x{065F}\x{0670}\x{06D6}-\x{06ED}]/u','',$s);
        return strtr($s, ['أ'=>'ا','إ'=>'ا','آ'=>'ا','ٱ'=>'ا','ى'=>'ي','ؤ'=>'و','ئ'=>'ي','ة'=>'ه','ک'=>'ك','ی'=>'ي']);
    }

    public static function matches($book, string $query, bool $categoryOnly=false): bool
    {
        $cat=$book->category;
        $words=[$cat?->name,$cat?->name_ar,$cat?->name_en];
        if (!$categoryOnly) array_push($words,$book->title,$book->author,$book->isbn);
        $haystack=self::normalize(implode(' ',$words));
        foreach(preg_split('/\s+/u',self::normalize($query)) as $term)
            if (!str_contains($haystack,$term)) return false;
        return true;
    }
}
