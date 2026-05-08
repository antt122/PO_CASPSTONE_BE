@AccessControl.authorizationCheck: #NOT_REQUIRED
@Analytics.dataCategory: #CUBE
@EndUserText.label: 'Interface View for PO Data Purchase Group Detail ALP'
define view entity ZI_PO_ALP_PRG as select from ekpo
  inner join ekko on  ekpo.ebeln = ekko.ebeln
{
  key ekpo.ebeln as PurchaseOrder,
  key ekpo.ebelp as PurchaseOrderItem,
  key ekko.bukrs as CompanyCode,
  key ekko.lifnr as Supplier,

      ekko.ekgrp as PurchasingGroup,
      ekko.bsart as PurchaseOrderType,
      ekko.ernam as CreatedBy,
      ekko.aedat as CreationDate,
      ekpo.matnr as Material,
      ekko.waers as Currency,
      
      case
          when ekko.aedat is initial or ekko.aedat = '00000000' then 'No Date'
          when dats_days_between(ekko.aedat, $session.system_date) <= 90  then 'Past 3 Months'
          when dats_days_between(ekko.aedat, $session.system_date) <= 180 then 'Past 6 Months'
          when dats_days_between(ekko.aedat, $session.system_date) <= 365 then 'Past 1 Year'
          else 'Older'
        end                                       as TimePeriodCategory,

      @DefaultAggregation: #SUM
      cast( 1 as abap.int4 ) as POCount,

      @Semantics.amount.currencyCode: 'Currency'
      @DefaultAggregation: #SUM
      cast( ekpo.netwr as abap.curr( 31, 2 ) ) as NetAmount,

      @Semantics.quantity.unitOfMeasure: 'Unit'
      @DefaultAggregation: #SUM
      cast( ekpo.menge as abap.quan( 31, 3 ) ) as Quantity,

      ekpo.meins as Unit,

      @DefaultAggregation: #SUM
      case ekko.frgzu
        when 'XX' then cast( 1 as abap.int4 )
                  else cast( 0 as abap.int4 )
      end as ApprovedCount
}
where ekpo.meins = 'EA'
