<?php

namespace App\Services;

use App\Models\Book;
use Illuminate\Support\Facades\DB;

class LibraryAgent
{
    // Local nearest-neighbour intent classifier. Short prompts never leave the server.
    private const EXAMPLES=[
        'late'=>['شو الكتب المتأخرة','متأخر','تأخر الإرجاع','تأخير','مين تأخر','المتأخرات','overdue','late returns'],
        'due'=>['مين لازم يرجع الكتب قريب','موعد الإرجاع','القادمة','التسليم قريب','المواعيد','due soon','upcoming returns'],
        'low'=>['شو ناقص بالمخزون','نفد','نفدت','نواقص المخزون','مخزون منخفض','المخزون','low stock','inventory','out of stock'],
        'pending'=>['شو الطلبات الجديدة','انتظار','قيد الانتظار','طلبات معلقة','pending orders','new orders'],
        'popular'=>['أكثر الكتب استعارة','الأكثر استعارة','الأكثر طلبا','الكتب الرائجة','top books','popular','most borrowed'],
        'summary'=>['شو وضع المكتبة','ملخص اليوم','ملخص','تقرير','overview','daily summary','report'],
    ];
    private const ACCESS=['late'=>'orders','due'=>'orders','pending'=>'orders','low'=>'stock','popular'=>'insights'];

    private function vector(string $text): array
    {
        $v=[];
        foreach (preg_split('/[^\p{L}\p{N}]+/u',CatalogSearch::normalize($text),-1,PREG_SPLIT_NO_EMPTY) as $w) {
            $w=preg_replace('/^ال/u','',$w);
            if (in_array($w,['شو','هل','عندي','هي','what','the','which','are','me','show','في','مين'],true)) continue;
            $v['word:'.$w]=2;
            for ($i=0;$i<mb_strlen($w)-2;$i++) $v[mb_substr($w,$i,3)]=1;
        }
        $norm=sqrt(array_sum(array_map(fn($n)=>$n*$n,$v)))?:1;
        return array_map(fn($n)=>$n/$norm,$v);
    }

    private function predict(string $question): ?string
    {
        $q=$this->vector($question);
        $best=.29;
        $intent=null;
        foreach (self::EXAMPLES as $key=>$samples) foreach ($samples as $example) {
            $score=0;
            foreach ($this->vector($example) as $k=>$weight) $score+=($q[$k]??0)*$weight;
            if ($score>$best) { $best=$score; $intent=$key; }
        }
        return $intent;
    }

    public function answer(int $owner,array $rights,string $question,bool $en): array
    {
        $intent=$this->predict($question);
        if (!$intent) return ['results'=>[],'hint'=>$en?'Try “overdue”, “low stock” or “summary”.':'جرّب سؤالاً عن المتأخرات أو المخزون أو ملخص اليوم.'];
        $results=[];
        foreach (self::ACCESS as $tool=>$right) {
            if ($intent!=='summary' && $tool!==$intent) continue;
            if (!in_array($right,$rights,true)) continue;
            $results[]=$this->lookup($owner,$tool,$en);
        }
        abort_unless($results,403,'هذا الاستعلام خارج صلاحياتك.');
        return ['results'=>$results,'as_of'=>now()->toIso8601String()];
    }

    private function lookup(int $owner,string $tool,bool $en): array
    {
        $loans=DB::table('order_items as i')->join('orders as o','o.id','=','i.order_id')
            ->join('books as b','b.id','=','i.book_id')->where('b.owner_id',$owner);
        if ($tool==='low') {
            $title=$en?'Two copies or fewer':'بقيت نسختان أو أقل';
            $rows=Book::whereOwnerId($owner)->where('quantity','<=',2)->orderBy('quantity')->get(['title','quantity'])
                ->map(fn($b)=>"$b->title · $b->quantity");
        } elseif ($tool==='pending') {
            $title=$en?'Awaiting preparation':'بانتظار التجهيز';
            $rows=$loans->where('o.status','pending')->distinct()->orderBy('o.id')->pluck('o.id')->map(fn($id)=>'#'.$id);
        } elseif ($tool==='popular') {
            $title=$en?'Most borrowed · copies':'الأكثر استعارة · عدد النسخ';
            $rows=$loans->whereIn('o.status',['sent','received'])->groupBy('b.id','b.title')
                ->selectRaw('b.title, SUM(i.quantity) as copies')->orderByDesc('copies')->get()->map(fn($b)=>"$b->title · $b->copies");
        } else {
            $late=$tool==='late';
            $title=$late?($en?'Overdue':'تجاوزت موعد الإرجاع'):($en?'Due within 3 days':'موعد الإرجاع خلال ٣ أيام');
            $today=today()->toDateString();
            $rows=$loans->whereIn('o.status',['sent','received'])->whereNull('i.returned_at')
                ->when($late,fn($q)=>$q->where('i.return_date','<',$today),
                    fn($q)=>$q->whereBetween('i.return_date',[$today,today()->addDays(3)->toDateString()]))
                ->orderBy('i.return_date')->get(['o.id','b.title','i.return_date'])
                ->map(fn($r)=>"#$r->id · $r->title · $r->return_date");
        }
        return ['tool'=>$tool,'title'=>$title,'total'=>$rows->count(),'lines'=>$rows->take(6)->values()];
    }
}
