@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vendor Evaluation Analytical Report'
@Metadata.allowExtensions: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define root view entity ZC_VEND_EVALT_ANA
  as select from ZI_VEND_EVALT1
  association [1..1] to ZC_VEND_EVALT1 as _VendorEvalt on  $projection.Supplier      = _VendorEvalt.Lifnr
                                                    and $projection.FiscalYear    = _VendorEvalt.Gjahr
                                                    and $projection.PostingPeriod = _VendorEvalt.Monat
{
  key Lifnr as Supplier,
  key Gjahr as FiscalYear,
  key Monat as PostingPeriod,
      Name1 as VendorName,
      
      @DefaultAggregation: #AVG 
      TotalScore,
      
      Erdat as CreatedOn,
      
      _VendorEvalt
}
