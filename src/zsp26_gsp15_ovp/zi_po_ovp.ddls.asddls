@AccessControl.authorizationCheck: #NOT_REQUIRED
@Analytics.dataCategory: #CUBE
@EndUserText.label: 'Data for Overview Page'
define view entity ZI_PO_OVP
  as select from    ekko as Header
    inner join      ekpo as Item        on Header.ebeln = Item.ebeln
    left outer join t001 as Company     on Header.bukrs = Company.bukrs
    left outer join lfa1 as Supplier    on Header.lifnr = Supplier.lifnr
    left outer join makt as ProductText on  Item.matnr        = ProductText.matnr
                                        and ProductText.spras = $session.system_language
    left outer join t024 as PurchGrp    on Header.ekgrp = PurchGrp.ekgrp
{
  key Header.ebeln                         as PoNumber,
  key Item.ebelp                           as PoItem,
      Header.lifnr                         as Supplier,
      Header.bukrs                         as CompanyCode,
      Company.butxt                        as CompanyName,
      Header.bsart                         as PoType,
      Header.aedat                         as CreationDate,
      Header.ekgrp                         as PurchasingGroup,
      PurchGrp.eknam                       as PurchGroupName,

      case
        when Header.aedat is initial or Header.aedat = '00000000' then ''
        when dats_days_between(Header.aedat, $session.system_date) <= 90  then '0 - 3 Months'
        when dats_days_between(Header.aedat, $session.system_date) <= 180 then '3 - 6 Months'
        when dats_days_between(Header.aedat, $session.system_date) <= 365 then '6 - 12 Months'
        else 'Older'
      end                                  as TimePeriodCategory,
      
      substring(Header.aedat, 1, 4)        as PoYear,
      substring(Header.aedat, 5, 2)        as PoMonth,
      concat(concat(substring(Header.aedat,5,2), '/'), substring(Header.aedat,1,4)) as MonthYear,
      
      Item.matnr                           as Material,
      Item.werks                           as Plant,
      Header.waers                         as Currency,
      Item.meins                           as Unit,
      Supplier.name1                       as SupplierName,
      ProductText.maktx                    as ProductName,
      Header.ernam                         as CreatedBy,
      Header.ekorg                         as PurchaseOrg,
      Header.frgke                         as ReleaseStatus,
      Item.lgort                           as StorageLocation,
  @Semantics.amount.currencyCode: 'Currency'
      @Aggregation.default: #SUM
      cast( Item.netwr as abap.dec(31,2) ) as ItemNetAmount,

      @Semantics.quantity.unitOfMeasure: 'Unit'
      @Aggregation.default: #SUM
      cast( Item.menge as abap.dec(13,3) ) as ItemQuantity,

      @Aggregation.default: #SUM
      cast( 1 as abap.int4 )               as POCount
}
