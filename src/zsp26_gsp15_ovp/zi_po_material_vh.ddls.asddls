@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help for Material'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
@Search.searchable: true
define view entity ZI_PO_MATERIAL_VH as select from mara
  left outer join makt on  mara.matnr = makt.matnr
                       and makt.spras = $session.system_language
{
      @Search.defaultSearchElement: true 
      @Search.fuzzinessThreshold: 0.8 
      @UI.textArrangement: #TEXT_FIRST
      @ObjectModel.text.element: ['MaterialDescription']
      @UI.lineItem: [{ position: 10 }]
  key mara.matnr    as Material,

      @EndUserText.label: 'Description'
      @Semantics.text: true
      @Search.defaultSearchElement: true  
      @Search.fuzzinessThreshold: 0.8
      @UI.lineItem: [{ position: 20 }]
      makt.maktx     as MaterialDescription,

      @EndUserText.label: 'Material Type'
      @UI.lineItem: [{ position: 30 }]
      mara.mtart     as MaterialType,

      @EndUserText.label: 'Material Group'
      @UI.lineItem: [{ position: 40 }]
      mara.matkl     as MaterialGroup,

      @EndUserText.label: 'Base Unit'
      @UI.lineItem: [{ position: 50 }]
      mara.meins     as BaseUnit
}
