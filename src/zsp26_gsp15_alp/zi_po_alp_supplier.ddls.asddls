@AccessControl.authorizationCheck: #NOT_REQUIRED
@Analytics.dataCategory: #CUBE
@EndUserText.label: 'Interface View for PO Data Supplier Detail ALP'
define view entity ZI_PO_ALP_SUPPLIER as select from ekko as Header
    inner join      ekpo as Item        on Header.ebeln = Item.ebeln
    left outer join t001 as Company     on Header.bukrs = Company.bukrs
    left outer join lfa1 as Supplier    on Header.lifnr = Supplier.lifnr
    left outer join makt as ProductText on  Item.matnr        = ProductText.matnr
                                        and ProductText.spras = $session.system_language
    left outer join t024 as PurchGrp    on Header.ekgrp = PurchGrp.ekgrp
{
  key Header.ebeln                              as PoNumber,
  key Item.ebelp                                as PoItem,

      Header.lifnr                              as Supplier,
      Supplier.name1                            as SupplierName,
      Header.bukrs                              as CompanyCode,
      Company.butxt                             as CompanyName,
      Header.bsart                              as PoType,
      Header.aedat                              as CreationDate,
      substring(Header.aedat, 1, 4)             as PoYear,
      substring(Header.aedat, 5, 2)             as PoMonth,
      Header.ekgrp                              as PurchasingGroup,
      PurchGrp.eknam                            as PurchGroupName,
      Header.ekorg                              as PurchaseOrg,
      Header.ernam                              as CreatedBy,
      Header.frgke                              as ReleaseStatus,
      Item.matnr                                as Material,
      ProductText.maktx                         as ProductName,
      Item.werks                                as Plant,
      Item.lgort                                as StorageLocation,
      Header.waers                              as Currency,
      Item.meins                                as Unit,
      Item.voleh                                as VolumeUnit,
      

      case
        when Header.aedat is initial or Header.aedat = '00000000' then ''
        when dats_days_between(Header.aedat, $session.system_date) <= 90  then 'Past 3 Months'
        when dats_days_between(Header.aedat, $session.system_date) <= 180 then 'Past 6 Months'
        when dats_days_between(Header.aedat, $session.system_date) <= 365 then 'Past 1 Year'
        else 'Older'
      end                                       as TimePeriodCategory,

      @Semantics.amount.currencyCode: 'Currency'
      @Aggregation.default: #SUM
      cast( Item.netwr as abap.dec(31,2) )      as TotalAmount,

      @Semantics.quantity.unitOfMeasure: 'Unit'
      @Aggregation.default: #SUM
      cast( Item.menge as abap.dec(31,3) )      as TotalQuantity,
      
      @Semantics.quantity.unitOfMeasure: 'Unit'
      @Aggregation.default: #SUM
      cast( Item.menge  as abap.dec(31,3) )   as TotalVolume
}

