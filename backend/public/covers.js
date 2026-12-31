'use strict';
// Book jackets are composed from the title, author and a set of original print motifs.
const inks=[
 ['#31233e','#ad5561','#ffca78'],['#053a44','#269795','#ffdda3'],
 ['#6b2035','#d96b49','#ffdda3'],['#10283e','#236086','#e4c283'],
 ['#224a39','#579166','#fbe59b'],['#442446','#b46d8d','#ffd6ab'],
 ['#202b56','#7484b5','#ffe6ae'],['#87402b','#d58d5d','#fff3bd'],
 ['#143844','#489b9f','#e3e3a9'],['#682732','#ad5052','#ffd2a0'],
 ['#2b2a34','#776d6a','#ebbf78'],['#45345e','#8878ad','#ffdfb4']
];
const repeat=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join('');
function printArt(index){
 const [a,b,c]=inks[index];
 const stars=repeat(17,i=>'<circle cx="'+(6+(i*37)%109)+'" cy="'+(8+(i*23)%74)+'" r="'+(i%3===0?1:.5)+'"/>');
 const lines=repeat(7,i=>'<path d="M0 '+(72+i*3)+'q30 -7 60 0t60 0" fill="none" stroke="'+c+'" opacity=".65" stroke-width=".6"/>');
 const moon='<circle cx="64" cy="33" r="20"/>';
 const peaks='<path d="M0 65 24 31 51 60 78 36 120 60V96H0Z" fill="'+b+'"/><path d="M0 75 37 52 62 68 90 44 120 68V96H0Z" fill="'+a+'"/>';
 const orbit=repeat(6,i=>'<ellipse cx="60" cy="46" rx="49" ry="17" stroke="'+c+'" stroke-width=".75" fill="none" transform="rotate('+i*30+' 60 46)"/>');
 const flower=repeat(12,i=>'<path d="M60 46Q37 22 60 3Q83 22 60 46Z" stroke="'+c+'" stroke-width=".8" fill="'+b+'" fill-opacity=".4" transform="rotate('+i*30+' 60 46)"/>');
 const trees=repeat(13,i=>'<path fill="'+a+'" d="M'+(i*10-6)+' 86l9 -'+(17+i*37%28)+' 9 '+(17+i*37%28)+'z"/>');
 const skyline=repeat(8,i=>'<path fill="'+(i%2?a:b)+'" d="M'+(i*16-4)+' 82v-'+(20+i*13%25)+'q10 -20 20 0V82Z"/><rect x="'+(i*16+5)+'" y="61" height="8" width="3"/>');
 const motif=[
  stars+moon+skyline+lines,
  stars+moon+peaks+lines,
  '<circle cx="60" cy="46" r="41" fill="'+b+'"/>'+flower+'<circle cx="60" cy="46" r="10"/>',
  stars+'<circle cx="60" cy="46" r="31" fill="'+b+'"/>'+orbit+'<circle cx="60" cy="46" r="8"/>',
  stars+moon+peaks+trees,
  stars+'<path d="M60 85Q15 53 24 9Q56 19 60 63Q60 18 98 9Q103 54 60 85" fill="'+b+'"/>'+repeat(12,i=>'<path d="M60 '+(85-i*4)+'l-'+(i*2+8)+' -23m'+(i*2+8)+' 23l'+(i*2+8)+' -23" stroke="'+c+'" fill="none" stroke-width=".6"/>'),
  stars+'<circle cx="60" cy="39" r="23"/><circle cx="69" cy="32" r="22" fill="'+a+'"/>'+lines,
  moon+'<path d="M0 63Q39 35 81 60T121 69V96H0Z" fill="'+b+'"/><path d="M0 80Q49 87 121 44V96H0Z" fill="'+a+'"/>'+lines,
  stars+'<path fill="'+b+'" d="M0 82Q60 65 120 75V96H0Z"/><path d="M43 69h36L66 82H52zm15-3V15L33 66zm5-1V25l18 40z"/>'+lines,
  stars+moon+'<path d="M0 85Q32 47 70 60L120 80V98H0Z" fill="'+b+'"/><path d="M11 80 37 36 67 80ZM65 80 86 48 110 80Z" fill="'+a+'"/>'+lines,
  stars+repeat(7,i=>'<path d="M'+(8+i*6)+' 89V50q0 -22 '+(52-i*6)+' -41q'+(52-i*6)+' 19 '+(52-i*6)+' 41v39" fill="none" stroke="'+c+'" stroke-width="1"/>')+'<circle cx="60" cy="51" r="10"/>',
  stars+'<circle cx="60" cy="48" r="27" fill="'+b+'"/>'+repeat(5,i=>'<path d="M12 '+(25+i*10)+'Q55 0 106 '+(44+i*9)+'M9 '+(30+i*10)+'Q50 96 105 '+(20+i*8)+'" stroke="'+c+'" stroke-width=".85" fill="none"/>')
 ][index];
 return '<svg class="print" aria-hidden="true" viewBox="0 0 120 96" fill="'+c+'">'+motif+'</svg>';
}
function jacket(book,spine=false){
 const index=(Number(book.id)*7+5)%inks.length;
 const [a,b,c]=inks[index];
 const style='style="--a:'+a+';--b:'+b+';--c:'+c+';--size:'+(String(book.title).length>20?'.85':'1')+'"';
 if(spine) return '<span class="spine" '+style+'><span>'+E(book.title)+'</span></span>';
 return '<span class="jacket" '+style+'><span class="by">'+E(book.author)+'</span><strong>'+E(book.title)+'</strong>'+printArt(index)+'<span class="stamp">وَرَق</span></span>';
}
function lamp(){
 return '<span class="lamp" aria-hidden="true"><i></i><b></b></span>';
}
function sprig(){
 return '<span class="sprig" aria-hidden="true">'+repeat(7,i=>'<i style="--rot:'+(i*17-51)+'deg;--h:'+(36+14*(i%3))+'px"></i>')+'<b></b></span>';
}
