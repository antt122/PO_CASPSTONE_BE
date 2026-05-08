@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'POs with at least one active item'

define view entity ZI_PO_WithActiveItems
  as select from ekpo
{
  key ebeln as PoNumber
}
where ekpo.loekz <> 'L'
group by ekpo.ebeln;
