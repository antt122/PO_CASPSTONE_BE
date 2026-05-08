@EndUserText.label: 'Value Help for PO Header Text (F0*)'
@AccessControl.authorizationCheck: #NOT_REQUIRED
//@ObjectModel.resultSet.sizeCategory: #XS 
@Search.searchable: true


define view entity ZI_PoHeaderTextVH
  as select from ZI_PoTextVH
{
  @Search.defaultSearchElement: true
  key TextId,
  
  @Search.defaultSearchElement: true
      Description
}
where TextId like 'F0%'
