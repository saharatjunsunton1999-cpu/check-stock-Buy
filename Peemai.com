
<!DOCTYPE html>
<html lang="th">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#145b3b">
<title>ระบบจัดซื้อและเช็กสต๊อก</title>
<style>
:root{--g:#145b3b;--m:#e5f3eb;--bg:#f4f7f5;--line:#d9e1dc;--ink:#1d2923}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font-family:system-ui,"Noto Sans Thai",sans-serif}
header{background:var(--g);color:white;padding:20px 15px}
main{max-width:850px;margin:auto;padding:12px}
h1{font-size:22px;margin:0}
h2{font-size:16px;margin:0;background:var(--m);padding:12px;color:var(--g)}
.card,.group{background:white;border:1px solid var(--line);border-radius:13px;margin-bottom:12px;overflow:hidden}
.card{padding:14px}
input,select{font:inherit;border:1px solid var(--line);border-radius:8px;padding:9px;min-width:0;width:100%;background:white}
button{border:0;border-radius:9px;padding:10px 12px;background:var(--g);color:white;font-weight:650;font-size:14px}
.secondary{background:#e8efea;color:#244332}
.danger{background:#fff0ed;color:#a33b2a}
.row{display:flex;gap:8px;flex-wrap:wrap;align-items:center}
.row>*{flex:1}
.stats{display:flex;justify-content:space-between;font-weight:700;font-size:14px}
.bar{height:9px;background:#e8eee9;border-radius:20px;margin:9px 0;overflow:hidden}
.fill{height:100%;background:#238653;width:0}
.item{padding:11px;border-top:1px solid var(--line)}
.itemtop{display:flex;gap:8px;align-items:center}
.itemname{flex:1;font-weight:650;font-size:14px}
.tick{width:22px;height:22px;accent-color:#18834b}
.item.done .itemname{text-decoration:line-through;color:#89958d}
.fields{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px;margin-top:9px}
.fields label{font-size:11px;color:#64736a}
.fields input{margin-top:3px;font-size:13px}
.total{font-weight:750;color:var(--g);margin-top:8px;font-size:14px}
.actions{display:flex;gap:6px}
.actions button{padding:7px 9px}
#search{margin-bottom:12px}
.summarybig{font-size:25px;font-weight:800;color:var(--g)}
small{color:#64736a}
@media(max-width:480px){
 .fields{grid-template-columns:repeat(2,minmax(0,1fr))}
 .actions button{font-size:12px}
}
@media print{
 button,#search,.no-print{display:none!important}
 body{background:white}
 .card,.group{break-inside:avoid}
}
</style>
</head>
<body>
<header>
<h1>ใบเช็กของจัดซื้อ — ปีใหม่ ชุดพิเศษ</h1>
<div style="font-size:13px;margin-top:5px">
50 คน · 4,300 บาท · วันที่ 30/12/69<br>
เตรียมก่อน 10.30 น. · ถึงหน้างาน 11.00 น.
</div>
</header>

<main>
<section class="card">
<div class="row">
<div>
<small>งบประมาณทั้งหมด (บาท)</small>
<input id="budget" type="number" value="4300" min="0">
</div>
<div>
<small>ยอดซื้อทั้งหมด</small>
<div class="summarybig" id="total">0 ฿</div>
</div>
</div>
<div class="row" style="margin-top:12px">
<div>
<small>งบประมาณคงเหลือ</small>
<strong id="remaining">4,300 ฿</strong>
</div>
<div>
<small>รายการที่ซื้อแล้ว</small>
<strong id="count">0 / 33</strong>
</div>
</div>
<div class="bar"><div class="fill" id="fill"></div></div>
<div class="stats"><span>ความคืบหน้า</span><span id="percent">0%</span></div>
</section>

<section class="card no-print">
<h2>เพิ่มวัตถุดิบใหม่</h2>
<div style="padding:12px">
<input id="newName" placeholder="ชื่อวัตถุดิบ เช่น ผักบุ้ง">
<div class="row" style="margin-top:8px">
<select id="newCat">
<option>เนื้อสัตว์และลูกชิ้น</option>
<option>ผักและของสด</option>
<option>ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ</option>
</select>
<input id="newQty" placeholder="จำนวน เช่น 2" type="number" min="0" step="any">
<input id="newUnit" placeholder="หน่วย เช่น กก.">
</div>
<button style="width:100%;margin-top:9px" onclick="addItem()">+ เพิ่มรายการ</button>
</div>
</section>

<input id="search" type="search" placeholder="ค้นหาวัตถุดิบ...">

<div id="lists"></div>

<section class="card">
<h2>เครื่องมือจัดการ</h2>
<div class="row" style="margin-top:12px">
<button class="secondary" onclick="exportCSV()">ส่งออก CSV</button>
<button class="secondary" onclick="window.print()">พิมพ์รายการ</button>
<button class="secondary" onclick="backup()">สำรองข้อมูล JSON</button>
</div>
<div class="row" style="margin-top:8px">
<button class="secondary" onclick="document.getElementById('restoreFile').click()">นำเข้าข้อมูล JSON</button>
<button class="danger" onclick="resetChecks()">ล้างเครื่องหมายติ๊ก</button>
</div>
<input id="restoreFile" type="file" accept=".json,application/json" hidden onchange="restore(event)">
<p><small>ข้อมูลบันทึกอัตโนมัติในเบราว์เซอร์เครื่องนี้</small></p>
</section>
</main>

<script>
const KEY='newyear-stock-v2';

const initial=[
['เนื้อสัตว์และลูกชิ้น','เนื้อไก่หั่นชิ้น (เขียวหวาน)',2,'กก.'],
['เนื้อสัตว์และลูกชิ้น','เนื้อหมูชิ้น (หมูแม็กกี้)',2,'กก.'],
['เนื้อสัตว์และลูกชิ้น','ไก่สับ (ลาบไก่)',2,'กก.'],
['เนื้อสัตว์และลูกชิ้น','กุ้ง (ต้มยำโป๊ะแตก)',1,'กก.'],
['เนื้อสัตว์และลูกชิ้น','หมึก (ต้มยำโป๊ะแตก)',1,'กก.'],
['เนื้อสัตว์และลูกชิ้น','เอ็นไก่ (ทอดกระเทียม)',2,'กก.'],
['ผักและของสด','มะเขือเปราะ',1,'กก.'],
['ผักและของสด','มะเขือพวง',0.3,'กก.'],
['ผักและของสด','โหระพา',0.3,'กก.'],
['ผักและของสด','พริกชี้ฟ้าแดง',0.2,'กก.'],
['ผักและของสด','หอมใหญ่',0.5,'กก.'],
['ผักและของสด','ต้นหอม',0.3,'กก.'],
['ผักและของสด','หอมแดง',0.5,'กก.'],
['ผักและของสด','ผักชีฝรั่ง',0.2,'กก.'],
['ผักและของสด','สะระแหน่',0.2,'กก.'],
['ผักและของสด','เห็ดฟาง / เห็ดนางฟ้า',0.5,'กก.'],
['ผักและของสด','ข่า',0.2,'กก.'],
['ผักและของสด','ตะไคร้',0.3,'กก.'],
['ผักและของสด','ใบมะกรูด',0.1,'กก.'],
['ผักและของสด','มะนาว',15,'ลูก'],
['ผักและของสด','พริกขี้หนู',0.3,'กก.'],
['ผักและของสด','กระเทียม',0.5,'กก.'],
['ผักและของสด','รากผักชี',0.1,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','กะทิ',2,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','พริกแกงเขียวหวาน',0.3,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','ซอสแม็กกี้',1,'ขวด'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','ข้าวคั่ว',0.2,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','พริกป่น',0.2,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','น้ำปลา',1,'ขวด'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','น้ำตาลปี๊บ / น้ำตาลทราย',0.5,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','แป้งทอดกรอบ',0.5,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','ข้าวสารหอมมะลิ',5,'กก.'],
['ของแห้ง เครื่องปรุง ข้าวสาร และอื่นๆ','ขนมจีน',5,'กก.']
];

let items=[];
try{
 const saved=JSON.parse(localStorage.getItem(KEY));
 items=Array.isArray(saved?.items)?saved.items:initial.map((x,i)=>({
 id:i+1,cat:x[0],name:x[1],qty:x[2],unit:x[3],
 actual:0,price:0,checked:false
 }));
}catch(e){items=initial.map((x,i)=>({
 id:i+1,cat:x[0],name:x[1],qty:x[2],unit:x[3],
 actual:0,price:0,checked:false
}));}

let budget=4300;
try{budget=Number(localStorage.getItem(KEY+'-budget'))||4300}catch(e){}

const money=n=>Number(n||0).toLocaleString('th-TH',{maximumFractionDigits:2});
function save(){
 localStorage.setItem(KEY,JSON.stringify({items}));
 localStorage.setItem(KEY+'-budget',budget);
}
function render(){
 const q=document.getElementById('search').value.toLowerCase();
 const cats=[...new Set(items.map(x=>x.cat))];
 let html='';
 cats.forEach(cat=>{
 const filtered=items.filter(x=>x.cat===cat&&x.name.toLowerCase().includes(q));
 if(!filtered.length)return;
 html+=`<section class="group"><h2>${esc(cat)} (${filtered.length})</h2>`;
 filtered.forEach(x=>{
 html+=`<div class="item ${x.checked?'done':''}">
 <div class="itemtop">
 <input class="tick" type="checkbox" ${x.checked?'checked':''} onchange="change(${x.id},'checked',this.checked)">
 <div class="itemname">${esc(x.name)}</div>
 <div class="actions">
 <button class="secondary" onclick="editItem(${x.id})">แก้ไข</button>
 <button class="danger" onclick="deleteItem(${x.id})">ลบ</button>
 </div>
 </div>
 <small>ต้องซื้อ ${x.qty} ${esc(x.unit)}</small>
 <div class="fields">
 <label>ซื้อจริง<input type="number" min="0" step="any" value="${x.actual}" onchange="change(${x.id},'actual',this.value)"></label>
 <label>หน่วย<input value="${esc(x.unit)}" onchange="change(${x.id},'unit',this.value)"></label>
 <label>ราคาต่อหน่วย<input type="number" min="0" step="any" value="${x.price}" onchange="change(${x.id},'price',this.value)"></label>
 <label>รวมเงิน<input value="${money(x.actual*x.price)} บาท" readonly></label>
 </div>
 <div class="total">รวม ${money(x.actual*x.price)} บาท</div>
 </div>`;
 });
 html+='</section>';
 });
 document.getElementById('lists').innerHTML=html||'<div class="card">ไม่พบรายการ</div>';
 const total=items.reduce((s,x)=>s+x.actual*x.price,0);
 const checked=items.filter(x=>x.checked).length;
 const pct=items.length?Math.round(checked/items.length*100):0;
 document.getElementById('total').textContent=money(total)+' ฿';
 document.getElementById('remaining').textContent=money(budget-total)+' ฿';
 document.getElementById('remaining').style.color=total>budget?'#c0392b':'#145b3b';
 document.getElementById('count').textContent=checked+' / '+items.length;
 document.getElementById('percent').textContent=pct+'%';
 document.getElementById('fill').style.width=pct+'%';
 document.getElementById('budget').value=budget;
 save();
}
function esc(s){
 return String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
}
function change(id,key,value){
 const x=items.find(a=>a.id===id);if(!x)return;
 if(key==='checked')x[key]=value;
 else if(key==='unit')x[key]=String(value);
 else x[key]=Math.max(0,Number(value)||0);
 render();
}
function addItem(){
 const name=document.getElementById('newName').value.trim();
 const qty=Number(document.getElementById('newQty').value);
 const unit=document.getElementById('newUnit').value.trim();
 const cat=document.getElementById('newCat').value;
 if(!name||!unit||!Number.isFinite(qty)||qty<0){alert('กรุณากรอกชื่อ จำนวน และหน่วยให้ครบ');return;}
 items.push({id:Date.now(),name,cat,qty,unit,actual:0,price:0,checked:false});
 document.getElementById('newName').value='';
 document.getElementById('newQty').value='';
 document.getElementById('newUnit').value='';
 render();
}
function editItem(id){
 const x=items.find(a=>a.id===id);if(!x)return;
 const name=prompt('แก้ไขชื่อวัตถุดิบ',x.name);
 if(name===null)return;
 const qty=prompt('แก้ไขจำนวนที่ต้องซื้อ',x.qty);
 if(qty===null)return;
 const unit=prompt('แก้ไขหน่วย',x.unit);
 if(unit===null)return;
 if(!name.trim()||!unit.trim()||!Number.isFinite(Number(qty))||Number(qty)<0){alert('ข้อมูลไม่ถูกต้อง');return;}
 x.name=name.trim();x.qty=Number(qty);x.unit=unit.trim();render();
}
function deleteItem(id){
 const x=items.find(a=>a.id===id);
 if(x&&confirm('ลบ '+x.name+' ใช่หรือไม่?')){
 items=items.filter(a=>a.id!==id);render();
 }
}
function resetChecks(){
 if(confirm('ต้องการล้างเครื่องหมายซื้อแล้วทั้งหมดหรือไม่?')){
 items.forEach(x=>x.checked=false);render();
 }
}
function exportCSV(){
 const rows=[['หมวด','วัตถุดิบ','จำนวนที่ต้องซื้อ','ซื้อจริง','หน่วย','ราคาต่อหน่วย','รวมเงิน','สถานะ']];
 items.forEach(x=>rows.push([x.cat,x.name,x.qty,x.actual,x.unit,x.price,x.actual*x.price,x.checked?'ซื้อแล้ว':'ยังไม่ซื้อ']));
 const csv='\ufeff'+rows.map(r=>r.map(v=>'"'+String(v).replace(/"/g,'""')+'"').join(',')).join('\r\n');
 download(new Blob([csv],{type:'text/csv;charset=utf-8'}),'รายการจัดซื้อ.csv');
}
function backup(){
 download(new Blob([JSON.stringify({items,budget},null,2)],{type:'application/json'}),'สำรองข้อมูลจัดซื้อ.json');
}
function download(blob,name){
 const a=document.createElement('a');const url=URL.createObjectURL(blob);
 a.href=url;a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
}
function restore(e){
 const f=e.target.files[0];if(!f)return;
 const reader=new FileReader();
 reader.onload=()=>{
 try{
 const data=JSON.parse(reader.result);
 if(!Array.isArray(data.items))throw Error();
 items=data.items;budget=Number(data.budget)||4300;render();
 alert('นำเข้าข้อมูลสำเร็จ');
 }catch(err){alert('ไฟล์ไม่ถูกต้อง');}
 e.target.value='';
 };
 reader.readAsText(f);
}
document.getElementById('search').addEventListener('input',render);
document.getElementById('budget').addEventListener('change',e=>{
 budget=Math.max(0,Number(e.target.value)||0);render();
});
render();
</script>
</body>
</html>
