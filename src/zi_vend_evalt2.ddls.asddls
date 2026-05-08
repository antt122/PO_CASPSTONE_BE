@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vendor Rating Detail'
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_VEND_EVALT2
  as select from ztb_vend_evalt
  association to parent ZI_VEND_EVALT1 as _Header
    on  $projection.lifnr = _Header.Lifnr
    and $projection.gjahr = _Header.Gjahr
    and $projection.monat = _Header.Monat
{
  key lifnr,
  key gjahr,
  key monat,
      score_1,
      score_2,
      score_3,
      score_4,
      score_5,
      score_6,
      erdat,
      erzet,
      ernam,
      timestamp,
      _Header.Name1 as VendorName,

      _Header
}
