@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help for PO Type'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
@Search.searchable: true
define view entity ZI_PO_TYPE_VH as select from t161
  left outer join t161t on  t161.bsart = t161t.bsart
                        and t161t.spras = $session.system_language
{ 
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      @UI.textArrangement: #TEXT_FIRST
      @ObjectModel.text.element: ['PoTypeDescription']
      @UI.lineItem: [{ position: 10 }]
  key t161.bsart    as PoType,

      @EndUserText.label: 'PO Type Description'
      @Semantics.text: true
      @UI.lineItem: [{ position: 20 }]
      t161t.batxt   as PoTypeDescription
}
