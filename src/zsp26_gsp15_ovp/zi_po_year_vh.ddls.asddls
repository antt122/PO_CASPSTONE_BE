@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help For Years'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_PO_YEAR_VH as select distinct from ekko
{
    key substring(aedat,1,4) as PoYear
}
where aedat <> '00000000' and dats_days_between( aedat, $session.system_date) <=1095
 