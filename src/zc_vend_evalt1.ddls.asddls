@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
@EndUserText.label: 'Projection View for ZI_VEND_EVALT1'
@ObjectModel.semanticKey: [ 'Lifnr', 'Gjahr', 'Monat' ]

define root view entity ZC_VEND_EVALT1
  provider contract transactional_query
  as projection on ZI_VEND_EVALT1
{
  key Lifnr,
  key Gjahr,
  key Monat,
      Name1,
      TotalScore,
      Erdat,
      Erzet,
      Ernam,
      Timestamp,

      _Item : redirected to composition child ZC_VEND_EVALT2
}
