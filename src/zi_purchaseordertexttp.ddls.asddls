@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'PO Header Text Interface'
define view entity ZI_PurchaseOrderTextTP
  as select from zpotext
  association to parent ZI_PurchaseOrderTP as _PoHeader 
    on $projection.PoNumber = _PoHeader.PoNumber
{
  key text_uuid         as TextUuid,      
  
  ponumber              as PoNumber,
  
  poitem                as PoItem,
  
  text_id               as TextId,        
  
  text_content          as TextContent,  
  
  local_last_changed_at as LocalLastChangedAt,
  
  _PoHeader
}
