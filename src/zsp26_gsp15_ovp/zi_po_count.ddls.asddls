@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'PO Header Count Helper'
define view entity ZI_PO_COUNT
  as select from ekko
{
  key ebeln as PoNumber,

  @Aggregation.default: #SUM
  cast( 1 as abap.int4 ) as POHeaderCount
}
 