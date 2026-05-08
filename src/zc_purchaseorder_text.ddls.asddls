@EndUserText.label: 'PO Header Text Projection'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
define view entity ZC_PurchaseOrder_Text
  as projection on ZI_PurchaseOrderTextTP
{
  key TextUuid,
  PoNumber,
  PoItem,

@UI.textArrangement: #TEXT_FIRST
  @Consumption.valueHelpDefinition: [{ 
      entity: { name: 'ZI_PoHeaderTextVH', element: 'TextId' },
      label: 'Select PO Note Type' 
  }] 
  TextId,


  @UI.multiLineText: true
  TextContent,
  
  LocalLastChangedAt,
  
  _PoHeader : redirected to parent ZC_PurchaseOrder
}
