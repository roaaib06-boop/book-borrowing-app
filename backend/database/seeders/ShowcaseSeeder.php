<?php

namespace Database\Seeders;

use App\Models\Book;
use App\Models\User;
use App\Models\Category;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class ShowcaseSeeder extends Seeder
{
    // [SHOWCASE] Example titles, stock and lending fees for the laptop presentation.
    public function run(): void
    {
        if (!app()->environment('testing') && (!config('app.showcase') || \Illuminate\Support\Facades\DB::connection()->getDatabaseName() !== database_path('showcase.sqlite'))) {
            throw new \LogicException('The showcase is intended for a local database only.');
        }
        $library = User::firstOrCreate(['phone' => 'showcase-library'], [
            'role' => 'owner', 'name' => 'مكتبة وَرَق', 'password' => Str::random(48),
        ]);
        $reader = User::firstOrCreate(['phone' => 'showcase-reader'], [
            'role' => 'borrower', 'name' => 'قارئ تجريبي', 'password' => Str::random(48),
        ]);
        foreach ([$library, $reader] as $account) {
            if ($account->wasRecentlyCreated) {
                $account->needs_password = true;
                $account->save();
            }
        }
        $categories = Category::pluck('id', 'name');
        $books = [
            ['النبي', 'جبران خليل جبران', 'Philosophy', 'تأملات شعرية في المحبة والعمل والحرية، يرويها المصطفى لأهل المدينة قبل رحيله.'],
            ['تاريخ العرب', 'فيليب حتّي', 'History', 'رحلة عبر العصور تتبع نشأة المدن والحياة الثقافية في العالم العربي.'],
            ['عالم صوفي', 'يوستين غاردر', 'Philosophy', 'رسائل غامضة تقود صوفي من أسئلتها الأولى إلى حوار طويل مع تاريخ الفلسفة.'],
            ['كليلة ودمنة', 'عبد الله بن المقفّع', 'Children', 'حكايات متداخلة تتحدث فيها الحيوانات عن الحكمة والصداقة وحسن التدبير.'],
            ['رجال في الشمس', 'غسّان كنفاني', 'Novels', 'ثلاثة فلسطينيين تجمعهم رحلة عبر الصحراء وأحلام معلّقة على الجانب الآخر من الحدود.'],
            ['تصميم الأشياء اليومية', 'دون نورمان', 'Arts', 'كيف توجهنا تفاصيل الأشياء التي نستخدمها كل يوم؟ مدخل إلى فهم التصميم من خلال التجربة.'],
            ['الأيام', 'طه حسين', 'Biography', 'يستعيد طه حسين طفولته في القرية ورحلته الطويلة في طلب العلم.'],
            ['مقدمة في الخوارزميات', 'توماس كورمن وآخرون', 'Technology', 'طرق دقيقة لتنظيم البيانات والبحث فيها، مع أمثلة على تحليل كفاءة الحلول.'],
            ['إلى المنارة', 'فرجينيا وولف', 'Novels', 'تتبدّل الذاكرة والزمن حول بيت ساحلي ورحلة مؤجّلة إلى منارة بعيدة.'],
            ['فنّ الحرب', 'سون تزو', 'Business', 'نص كلاسيكي موجز عن التخطيط وتقدير الموارد وفهم الظروف قبل اتخاذ القرار.'],
            ['ديوان المتنبي', 'أبو الطيب المتنبي', 'Poetry', 'مختارات من الشعر العربي تجمع بين وصف الرحلات والاعتزاز بالنفس والتأمل في تقلّب الأيام.'],
            ['مقدمة ابن خلدون', 'عبد الرحمن بن خلدون', 'History', 'قراءة في العمران وأحوال الجماعات وصعود الدول وتحوّلها.'],
            ['الكون', 'كارل ساغان', 'Science', 'من الذرّة إلى المجرّات البعيدة، رحلة في تاريخ اكتشاف الإنسان لمكانه في الكون.'],
            ['النظرات', 'مصطفى لطفي المنفلوطي', 'Arts', 'مقالات أدبية وقصص قصيرة تتأمل أحوال المجتمع وتفاصيل الحياة اليومية.'],
            ['قصة تجاربي مع الحقيقة', 'مهاتما غاندي', 'Biography', 'سيرة يراجع فيها غاندي اختياراته وتجاربه الشخصية وتشكّل أفكاره.'],
            ['تاريخ موجز للزمان', 'ستيفن هوكينغ', 'Science', 'مدخل إلى الزمن والثقوب السوداء والأسئلة التي تشغل علماء الكون.'],
            ['موسم الهجرة إلى الشمال', 'الطيّب صالح', 'Novels', 'عودة إلى قرية على ضفاف النيل تفتح باباً لحكاية عن الغربة والذاكرة والهوية.'],
            ['العادات الذرية', 'جيمس كلير', 'Business', 'كيف يغيّر تصميم البيئة وتكرار أفعال صغيرة مسار عاداتنا اليومية؟'],
            ['أوراق الزيتون', 'محمود درويش', 'Poetry', 'مختارات شعرية تدور حول الأرض والمنافي والحنين إلى البيت الأول.'],
            ['الشفرة النظيفة', 'روبرت مارتن', 'Technology', 'ممارسات عملية لاختيار الأسماء وتنظيم الدوال وكتابة شيفرة يسهل على الفريق قراءتها.'],
            ['رحلة إلى مركز الأرض', 'جول فيرن', 'Novels', 'تقود مخطوطة قديمة أستاذاً وابن أخيه إلى مغامرة تحت سطح الأرض تنطلق من آيسلندا.'],
            ['الأمير الصغير', 'أنطوان دو سانت إكزوبيري', 'Children', 'مسافر صغير يروي لطيّار في الصحراء حكايات الكواكب التي زارها ووردة تركها خلفه.'],
            ['ذاكرة للنسيان', 'محمود درويش', 'Biography', 'يوم في بيروت سنة 1982 تتداخل فيه رائحة القهوة مع أسئلة الذاكرة والحصار.'],
            ['ليالي ألف ليلة', 'نجيب محفوظ', 'Novels', 'على أطراف مدينة قديمة، تتقاطع حكايات أهل الحارة مع مصائر الجن والتجّار والغرباء.'],
        ];
        foreach ($books as $index => [$title, $author, $category, $description]) {
            Book::firstOrCreate(['title' => $title, 'owner_id' => $library->id], [
                'author' => $author, 'category_id' => $categories[$category], 'description' => $description,
                'price' => 3000 + ($index % 7) * 500, 'quantity' => 2 + ($index * 3) % 8,
            ]);
        }
        if ($reader->wasRecentlyCreated) {
            foreach (['pending', 'preparing', 'sent', 'received'] as $index => $status) {
                $book = $library->books()->orderBy('id')->skip($index)->firstOrFail();
                $order = $reader->orders()->create(['delivery_address' => 'دمشق · عنوان تجريبي',
                    'payment_info' => 'cash', 'payment_status' => $index > 1 ? 'paid' : 'unpaid',
                    'status' => $status, 'inventory_deducted' => $index > 1]);
                $order->items()->create(['book_id' => $book->id, 'quantity' => 1,
                    'unit_price' => $book->price, 'return_date' => today()->addDays(8 + $index)]);
                if ($index > 1) $book->decrement('quantity');
            }
        }
    }
}
