"use strict";

let dataSource = "excel";
let googleToken = "";
let googleTokenExpires = 0;
let googleSheet = null;
let googleCandidate = null;
let googleBusy = false;
let googleLibraries = null;
const GOOGLE_SCOPE = "https://www.googleapis.com/auth/drive.file";
const GOOGLE_API = "https://sheets.googleapis.com/v4/spreadsheets/";

function googleConfig(){
  return {clientId:$("#googleClientId").value.trim(),apiKey:$("#googleApiKey").value.trim(),projectNumber:$("#googleProjectNumber").value.trim()};
}
function googleStatus(message){$("#googleStatus").textContent=message;}
function googleControls(){
  $("#googleConnectBtn").disabled=googleBusy||!googleLibrariesReady;
  $("#googleCreateBtn").disabled=googleBusy||!googleLibrariesReady;
  $("#googleOpenTabBtn").disabled=googleBusy||!googleCandidate;
}
let googleLibrariesReady=false;
function loadGoogleScript(src){
  return new Promise((resolve,reject)=>{
    const script=document.createElement("script");script.src=src;script.async=true;
    const timeout=setTimeout(()=>{script.remove();reject(new Error("Google 載入逾時，請檢查網路後重試。"));},20000);
    script.onload=()=>{clearTimeout(timeout);resolve();};
    script.onerror=()=>{clearTimeout(timeout);script.remove();reject(new Error("無法載入 Google，請檢查網路或瀏覽器的阻擋設定。"));};
    document.head.appendChild(script);
  });
}
async function prepareGoogle(){
  if(!googleLibraries)googleLibraries=(async()=>{
    await Promise.all([loadGoogleScript("https://accounts.google.com/gsi/client"),loadGoogleScript("https://apis.google.com/js/api.js")]);
    await new Promise((resolve,reject)=>gapi.load("picker",{callback:resolve,onerror:()=>reject(new Error("無法載入檔案選擇器。")),timeout:20000,ontimeout:()=>reject(new Error("檔案選擇器載入逾時。"))}));
    googleLibrariesReady=true;
  })().catch(err=>{googleLibraries=null;throw err;});
  return googleLibraries;
}
async function showGoogleDialog(){
  if(saving)return;
  googleCandidate=null;$("#googleTabPanel").classList.add("hidden");
  if(!googleConfig().clientId)$("#googleDialog details").open=true;
  googleStatus("正在載入 Google…");$("#googleDialog").showModal();googleControls();
  try{await prepareGoogle();googleStatus("登入並選擇你要使用的試算表，或建立新表。");}catch(err){googleStatus(err.message);}
  googleControls();
}
function requestGoogleToken(){
  const config=googleConfig();
  if(!config.clientId)throw new Error("請先填入 OAuth Client ID。");
  if(location.protocol==="file:")throw new Error("Google 模式請使用 GitHub Pages 或 localhost 網址開啟，不能直接開啟本機 HTML。");
  return new Promise((resolve,reject)=>{
    const client=google.accounts.oauth2.initTokenClient({client_id:config.clientId,scope:GOOGLE_SCOPE,
      callback:response=>{
        if(response.error)return reject(new Error(response.error_description||response.error));
        if(!google.accounts.oauth2.hasGrantedAllScopes(response,GOOGLE_SCOPE))return reject(new Error("需要授權所選試算表的讀寫權限。"));
        googleToken=response.access_token;googleTokenExpires=Date.now()+Number(response.expires_in)*1000-30000;
        resolve();
      },error_callback:error=>reject(new Error(error.type==="popup_closed"?"已取消 Google 授權。":"無法開啟 Google 登入視窗，請允許彈出視窗。"))});
    client.requestAccessToken({prompt:"select_account"});
  });
}
async function sheetsRequest(path,options={}){
  if(!googleToken||Date.now()>=googleTokenExpires)throw new Error("Google 授權已到期，請按「Google Sheets」重新登入並開啟試算表。此次變更未儲存。");
  const response=await fetch(GOOGLE_API+path,{...options,headers:{Authorization:"Bearer "+googleToken,"Content-Type":"application/json",...options.headers}});
  const body=await response.json().catch(()=>({}));
  if(!response.ok){
    if(response.status===401){googleToken="";throw new Error("Google 授權已失效，請重新連線。");}
    if(response.status===429)throw new Error("Google 請求次數已達上限，請稍後重新讀取再試。");
    throw new Error(body.error?.message||"Google Sheets 請求失敗（"+response.status+"）。");
  }
  return body;
}
function sheetA1(title,columnCount=22){return "'"+title.replace(/'/g,"''")+"'!A:"+colName(Math.min(columnCount,22));}
async function sheetValues(id,title,columnCount=22){
  const body=await sheetsRequest(encodeURIComponent(id)+"/values/"+encodeURIComponent(sheetA1(title,columnCount))+"?valueRenderOption=UNFORMATTED_VALUE&dateTimeRenderOption=SERIAL_NUMBER");
  return body.values||[];
}
function ownedSheetSnapshot(values){
  const rows=values.map(row=>DATA_COLS.map(col=>row[colIndex(col)-1]??""));
  while(rows.length&&rows[rows.length-1].every(value=>value===""))rows.pop();
  return JSON.stringify(rows);
}
function recordsFromGoogle(values){
  const header=values[0]||[];
  const hasData=values.some(row=>DATA_COLS.some(col=>(row[colIndex(col)-1]??"")!==""));
  if(!hasData)return [];
  if(HEADERS.some((name,i)=>String(header[i]??"").trim()!==name))throw new Error("工作表第一列 A～K 欄格式不符。請選擇記帳工作表，或建立新表。需要："+HEADERS.join("、"));
  for(let i=0;i<DETAIL_COLS.length;i++){
    const index=colIndex(DETAIL_COLS[i])-1;
    if(header[index]&&String(header[index]).trim()!==DETAIL_HEADERS[i])throw new Error(DETAIL_COLS[i]+" 欄已有其他用途，請改用專用工作表，避免覆蓋原資料。");
    if(!header[index]&&values.slice(1).some(row=>(row[index]??"")!==""))throw new Error(DETAIL_COLS[i]+" 欄已有未標示用途的資料，請改用專用工作表。");
  }
  return values.slice(1).flatMap((row,i)=>{
    if(!row.slice(0,11).some(value=>value!==""&&value!=null))return [];
    const date=row[2];
    let orderDate=typeof date==="number"?new Date(Date.UTC(1899,11,30)+Math.round(date)*86400000).toISOString().slice(0,10):String(date||"").replace(/\//g,"-");
    if(orderDate){const match=/^(\d{4})-(\d{1,2})-(\d{1,2})$/.exec(orderDate);if(!match)throw new Error("第 "+(i+2)+" 列下單日格式不支援，請使用試算表日期或 YYYY-MM-DD。");orderDate=match[1]+"-"+match[2].padStart(2,"0")+"-"+match[3].padStart(2,"0");}
    const r={id:`sheet-${i+2}-${Math.random().toString(16).slice(2)}`,platform:String(row[0]||""),status:String(row[1]||""),orderDate,
      arrivalMonth:Number(row[3])||0,product:String(row[4]||""),productLink:String(row[5]||""),image1:String(row[6]||""),image2:String(row[7]||""),payment:String(row[8]||""),quantity:Number(row[9])||0,price:Number(row[10])||0,
      cardTotal:Number(row[13])||0,productPrice:Number(row[14])||0,transferred:Number(row[15])||0,codAmount:Number(row[16])||0,shipping:Number(row[17])||0,
      shippingGroup:String(row[18]||""),originalShipping:Number(row[19])||0,sharedShipping:Number(row[20])||0,sourceRecordsJSON:String(row[21]||"")};
    if(!row.slice(13,18).some(value=>Number(value)!==0&&value!=null)&&r.price){if(r.payment==="刷卡")r.cardTotal=r.price;else if(r.payment==="到付")r.productPrice=r.price;else if(r.payment==="匯款+到付")r.transferred=r.price;}
    if(r.sourceRecordsJSON){try{const original=JSON.parse(r.sourceRecordsJSON);if(!Array.isArray(original)||!original.length||original.some(item=>!item||typeof item!=="object"))throw Error();}catch{throw new Error("第 "+(i+2)+" 列合併前紀錄資料格式有誤。");}}
    return [r];
  });
}
function googleRecordRows(){
  const header=[...HEADERS,"","",...DETAIL_HEADERS];
  return [header,...records.map(r=>[r.platform,r.status,r.orderDate,r.arrivalMonth,r.product,r.productLink,r.image1,r.image2,r.payment,r.quantity,r.price,"","",r.cardTotal,r.productPrice,r.transferred,r.codAmount,r.shipping,r.shippingGroup||"",r.shippingGroup?r.originalShipping:"",r.shippingGroup?r.sharedShipping:"",r.sourceRecordsJSON||""])];
}
function googleCell(value){return value===""||value==null?{}:{userEnteredValue:typeof value==="number"?{numberValue:value}:{stringValue:String(value)}};}
function googleWriteRequests(sheet,rows,endRow){
  const requests=[];
  if(endRow>sheet.rowCount)requests.push({appendDimension:{sheetId:sheet.sheetId,dimension:"ROWS",length:endRow-sheet.rowCount}});
  if(sheet.columnCount<22)requests.push({appendDimension:{sheetId:sheet.sheetId,dimension:"COLUMNS",length:22-sheet.columnCount}});
  for(const [start,end] of [[0,11],[13,22]])requests.push({updateCells:{range:{sheetId:sheet.sheetId,startRowIndex:0,endRowIndex:endRow,startColumnIndex:start,endColumnIndex:end},rows:rows.map(row=>({values:row.slice(start,end).map(googleCell)})),fields:"userEnteredValue"}});
  return requests;
}
async function loadGoogleSheet(id,sheet){
  const values=await sheetValues(id,sheet.title,sheet.columnCount),nextRecords=recordsFromGoogle(values);
  const name=googleCandidate?.id===id?googleCandidate.name:sheet.name||"Google Sheets";
  googleSheet={...sheet,id,name,snapshot:ownedSheetSnapshot(values),lastRows:values.length};
  records=nextRecords;date1904=false;normalizeShippingGroups();shippingSelection.clear();dataSource="google";fileHandle=null;
  fileName=name;$("#fileName").textContent=fileName+" / "+sheet.title;
  updateSourceUI();render();setSaveState("saved","已連線");els.start.classList.add("hidden");els.app.classList.remove("hidden");
}
async function saveGoogleSheet(){
  if(!googleSheet||saving)return false;
  saving=true;updateShippingSelection();setSaveState("saving","儲存到 Google…");
  try{
    const current=await sheetValues(googleSheet.id,googleSheet.title,googleSheet.columnCount);
    if(ownedSheetSnapshot(current)!==googleSheet.snapshot)throw new Error("試算表已被其他頁面或裝置修改。此次變更未寫入，請先重新讀取再操作。");
    const rows=googleRecordRows(),endRow=Math.max(rows.length,googleSheet.lastRows,1);
    await sheetsRequest(encodeURIComponent(googleSheet.id)+":batchUpdate",{method:"POST",body:JSON.stringify({requests:googleWriteRequests(googleSheet,rows,endRow)})});
    googleSheet.snapshot=ownedSheetSnapshot(rows);googleSheet.lastRows=rows.length;googleSheet.rowCount=Math.max(googleSheet.rowCount,endRow);googleSheet.columnCount=Math.max(googleSheet.columnCount,22);
    setSaveState("saved","已儲存到 Google");return true;
  }catch(err){setSaveState("error","儲存失敗");alert("寫入 Google Sheets 失敗：\n"+err.message);return false;}
  finally{saving=false;updateShippingSelection();}
}
function updateSourceUI(){
  const cloud=dataSource==="google";
  $("#sourceSubtitle").textContent=cloud?"Google Sheets 雲端版":"Excel 直存版";
  $("#reloadBtn").textContent=cloud?"重新讀取試算表":"重新讀取 Excel";
  $("#recordForm button[type=submit]").textContent=cloud?"儲存到 Google Sheets":"儲存並寫入 Excel";
  $("#sourceLabel").textContent=cloud?"資料來源：Google Sheets / "+googleSheet.title:"資料來源：Excel 第一個工作表";
  $("#sourceNote").textContent=cloud?"增刪改及合併後自動寫回所選 Google 工作表。L、M 欄與其他分頁保留。請勿同時在多個裝置編輯。":"每次增刪改會寫回授權的 Excel；L、M 欄保留，N～V 欄記錄價格明細與合併資料。";
  $("#openGoogleSheetBtn").classList.toggle("hidden",!cloud);
}
function pickGoogleSheet(){
  const config=googleConfig();if(!config.apiKey||!/^\d+$/.test(config.projectNumber))throw new Error("請填入 Picker API Key 與 Google Cloud 專案編號（數字）。");
  return new Promise(resolve=>{
    new google.picker.PickerBuilder().setOAuthToken(googleToken).setDeveloperKey(config.apiKey).setAppId(config.projectNumber).setOrigin(location.origin)
      .addView(new google.picker.DocsView(google.picker.ViewId.SPREADSHEETS).setMimeTypes("application/vnd.google-apps.spreadsheet")).setCallback(data=>{
        if(data.action===google.picker.Action.PICKED)resolve(data.docs[0]);else if(data.action===google.picker.Action.CANCEL)resolve(null);
      }).build().setVisible(true);
  });
}
async function googleAction(create){
  if(googleBusy||saving)return;googleBusy=true;googleControls();googleStatus("等待 Google 授權…");
  try{
    if(!create){const config=googleConfig();if(!config.apiKey||!/^\d+$/.test(config.projectNumber))throw new Error("請填入 Picker API Key 與 Google Cloud 專案編號（數字）。");}
    await requestGoogleToken();
    if(create){
      googleStatus("正在建立試算表…");
      const created=await sheetsRequest("",{method:"POST",body:JSON.stringify({properties:{title:"敗家紀錄"},sheets:[{properties:{title:"敗家紀錄",gridProperties:{rowCount:1000,columnCount:22,frozenRowCount:1}}}]})});
      const properties=created.sheets[0].properties,sheet={sheetId:properties.sheetId,title:properties.title,...properties.gridProperties};
      const header=[...HEADERS,"","",...DETAIL_HEADERS];
      await sheetsRequest(encodeURIComponent(created.spreadsheetId)+":batchUpdate",{method:"POST",body:JSON.stringify({requests:googleWriteRequests(sheet,[header],1)})});
      googleCandidate={id:created.spreadsheetId,name:"敗家紀錄"};await loadGoogleSheet(created.spreadsheetId,sheet);$("#googleDialog").close();showToast("已建立並連線 Google Sheets");
    }else{
      // Picker is outside the native dialog's top layer, so release the modal first.
      $("#googleDialog").close();
      let picked;
      try{picked=await pickGoogleSheet();}finally{$("#googleDialog").showModal();}
      if(!picked){googleStatus("已取消選擇試算表。");return;}
      googleCandidate=null;$("#googleTabPanel").classList.add("hidden");
      const metadata=await sheetsRequest(encodeURIComponent(picked.id)+"?fields=spreadsheetId,properties(title),sheets(properties)");
      const sheets=metadata.sheets.filter(s=>!s.properties.sheetType||s.properties.sheetType==="GRID").map(s=>({sheetId:s.properties.sheetId,title:s.properties.title,...s.properties.gridProperties}));
      if(!sheets.length)throw new Error("試算表沒有可讀寫的一般工作表。");
      googleCandidate={id:picked.id,name:metadata.properties.title,sheets};
      $("#googleTabSelect").innerHTML=sheets.map(s=>`<option value="${s.sheetId}">${esc(s.title)}</option>`).join("");
      $("#googleTabPanel").classList.remove("hidden");googleStatus("已選擇「"+metadata.properties.title+"」，請選擇記帳工作表並開啟。");
    }
  }catch(err){googleStatus(err.message);}finally{googleBusy=false;googleControls();}
}
$("#googleConnectBtn").addEventListener("click",()=>googleAction(false));
$("#googleCreateBtn").addEventListener("click",()=>googleAction(true));
$("#googleOpenTabBtn").addEventListener("click",async()=>{
  if(!googleCandidate||googleBusy||saving)return;googleBusy=true;googleControls();
  try{const sheet=googleCandidate.sheets.find(s=>String(s.sheetId)===$("#googleTabSelect").value);await loadGoogleSheet(googleCandidate.id,sheet);$("#googleDialog").close();showToast("已連線 Google Sheets");}catch(err){googleStatus(err.message);}finally{googleBusy=false;googleControls();}
});
for(const id of ["#googleStartBtn","#googleModeBtn"])$(id).addEventListener("click",showGoogleDialog);
$("#closeGoogleBtn").addEventListener("click",()=>{if(!googleBusy)$("#googleDialog").close();});
$("#googleDialog").addEventListener("cancel",e=>{if(googleBusy)e.preventDefault();});
$("#openGoogleSheetBtn").addEventListener("click",()=>{if(googleSheet)window.open("https://docs.google.com/spreadsheets/d/"+encodeURIComponent(googleSheet.id)+"/edit#gid="+googleSheet.sheetId,"_blank","noopener");});
const googleDefaults=window.GOOGLE_SHEETS_CONFIG||{};
$("#googleClientId").value=googleDefaults.clientId||"";$("#googleApiKey").value=googleDefaults.apiKey||"";$("#googleProjectNumber").value=googleDefaults.projectNumber||"";
updateSourceUI();
restoreLastFileHandle();

function downloadGoogleBackup(){
  const before={worksheetDoc,workbookDoc,worksheetEntry,workbookEntry,zipEntries,styleByCol,date1904};
  try{
    zipEntries=blankWorkbookEntries();worksheetEntry=entry("xl/worksheets/sheet1.xml");workbookEntry=entry("xl/workbook.xml");
    worksheetDoc=parseXml(worksheetEntry.data,"worksheet");workbookDoc=parseXml(workbookEntry.data,"workbook");date1904=false;captureStyles();
    writeRecordsIntoWorksheet();worksheetEntry.data=serializeXml(worksheetDoc);workbookEntry.data=serializeXml(workbookDoc);
    const url=URL.createObjectURL(writeZip(zipEntries)),a=document.createElement("a");a.href=url;a.download=(fileName||"敗家紀錄")+"_副本.xlsx";a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
  }finally{({worksheetDoc,workbookDoc,worksheetEntry,workbookEntry,zipEntries,styleByCol,date1904}=before);}
}
