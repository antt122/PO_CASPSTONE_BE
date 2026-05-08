@AbapCatalog.sqlViewName: 'ZPOPERVH'
@EndUserText.label: 'Value Help for Time'
@ObjectModel.resultSet.sizeCategory: #XS
define view ZI_PO_TIME_VH as select from I_Language
{
      @ObjectModel.text.element: ['PeriodText']
     
  key cast( '0' as abap.char(1) ) as PeriodID,

      @EndUserText.label: 'Period'
      cast( '' as abap.char(20) ) as PeriodText
}
where Language = $session.system_language

union all 
 
select from I_Language
{
  key cast( '1' as abap.char(1) ) as PeriodID,
      cast( '0 - 3 Months' as abap.char(20) ) as PeriodText
}
where Language = $session.system_language

union all 

select from I_Language
{
  key cast( '2' as abap.char(1) ) as PeriodID,
      cast( '3 - 6 Months' as abap.char(20) ) as PeriodText
}
where Language = $session.system_language

union all 

select from I_Language
{
  key cast( '3' as abap.char(1) ) as PeriodID,
      cast( '6 - 12 Months' as abap.char(20) ) as PeriodText
}
where Language = $session.system_language

union all 

select from I_Language
{
  key cast( '4' as abap.char(1) ) as PeriodID,
      cast( 'Older' as abap.char(20) ) as PeriodText
}
where Language = $session.system_language
