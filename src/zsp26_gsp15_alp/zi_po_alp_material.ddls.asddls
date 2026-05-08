@AccessControl.authorizationCheck: #NOT_REQUIRED
@Analytics.dataCategory: #CUBE
@EndUserText.label: 'Interface View for PO Data Material Detail ALP'
define view entity ZI_PO_ALP_MATERIAL as select from ekpo 
  inner join      ekko on  ekpo.ebeln = ekko.ebeln
  inner join      mara on  ekpo.matnr = mara.matnr
  left outer join makt on  makt.matnr = ekpo.matnr
                        and makt.spras = $session.system_language
{
    key ekpo.matnr   as Material,
    key ekpo.werks   as Plant,
    key ekko.bukrs   as CompanyCode,
    key mara.matkl   as MaterialGroup,

        makt.maktx   as ProductName,
        mara.mtart   as MaterialType,
        ekpo.meins   as Unit,
        ekko.waers   as Currency,
        ekko.lifnr   as Vendor,
        ekko.ekgrp   as PurchasingGroup,
        ekko.ernam   as CreatedBy,
        ekko.aedat   as CreationDate,
        ekko.bsart   as PurchaseOrderType,
        
        case
          when ekko.aedat is initial or ekko.aedat = '00000000' then 'No Date'
          when dats_days_between(ekko.aedat, $session.system_date) <= 90  then 'Past 3 Months'
          when dats_days_between(ekko.aedat, $session.system_date) <= 180 then 'Past 6 Months'
          when dats_days_between(ekko.aedat, $session.system_date) <= 365 then 'Past 1 Year'
          else 'Older'
        end                                       as TimePeriodCategory,

        @Semantics.quantity.unitOfMeasure: 'Unit'
        @DefaultAggregation: #SUM
        cast( ekpo.menge as abap.quan(31,3) ) as TotalVolume,

        @DefaultAggregation: #SUM
        cast( 1 as abap.int4 ) as ItemCount
        
}
where ekpo.matnr != '' and ekpo.meins = 'EA'
