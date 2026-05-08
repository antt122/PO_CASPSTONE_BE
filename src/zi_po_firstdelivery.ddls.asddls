@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'First/Earliest Delivery Date of PO'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define view entity ZI_PO_FirstDelivery 
  as select from eket
{
  key ebeln as PoNumber,
  
  min(eindt) as FirstDeliveryDate
}
where etenr = '0001' 
group by 
  ebeln
