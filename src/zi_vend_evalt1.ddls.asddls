@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Vendor with Overall Rating'

define root view entity ZI_VEND_EVALT1
  as select from ztb_vend_evalt as VendEvalt
    join         lfa1           as Lfa1 on VendEvalt.lifnr = Lfa1.lifnr
  composition [0..*] of ZI_VEND_EVALT2 as _Item
{
  key VendEvalt.lifnr                                   as Lifnr,
  key VendEvalt.gjahr                                   as Gjahr,
  key VendEvalt.monat                                   as Monat,
      Lfa1.name1                                        as Name1,
      cast( VendEvalt.total_score as abap.dec( 5, 2 ) ) as TotalScore,
      VendEvalt.erdat                                   as Erdat,
      VendEvalt.erzet                                   as Erzet,
      VendEvalt.ernam                                   as Ernam,
      VendEvalt.timestamp                               as Timestamp,
      _Item
}
