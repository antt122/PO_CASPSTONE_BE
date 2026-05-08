@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Order Item'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: {serviceQuality: #C, sizeCategory: #L, dataClass: #MASTER}

/* This section configures the Item entity as a Child of the PO Header, 
   establishing the Composition relationship required for the transactional RAP model.
*/
define view entity ZI_PurchaseOrderItemTP
  as select from ekpo
  association to parent ZI_PurchaseOrderTP as _PoHeader on $projection.PoNumber = _PoHeader.PoNumber
  
/* This section configures the integration with SAP Standard Master Data, 
     enabling Value Helps and automated data retrieval for Products, Plants, and Units.
  */
  association [0..1] to I_Product          as _Product          on $projection.Material = _Product.Product
  association [0..1] to I_Plant            as _Plant            on $projection.Plant = _Plant.Plant
  association [0..1] to I_StorageLocation  as _StorageLocation  on $projection.Plant = _StorageLocation.Plant 
                                                                and $projection.StorageLocation = _StorageLocation.StorageLocation
  association [0..1] to I_MaterialGroup    as _MaterialGroup    on $projection.MaterialGroup = _MaterialGroup.MaterialGroup
  association [0..1] to I_UnitOfMeasure    as _OrderUnit        on $projection.Unit = _OrderUnit.UnitOfMeasure
  association [0..1] to I_Currency         as _Currency         on $projection.DocumentCurrency = _Currency.Currency
  association [0..1] to eket as _ScheduleLine on  $projection.PoNumber = _ScheduleLine.ebeln
                                            and $projection.PoItem   = _ScheduleLine.ebelp
                                            and _ScheduleLine.etenr  = '0001' 
{
  key ebeln                          as PoNumber,
  key ebelp                          as PoItem,
      matnr                          as Material,
      txz01                          as ShortText,
      matkl                          as MaterialGroup,
      idnlf                          as SupplierMaterialNumber,
      mfrpn                          as ManufacturerPartNmbr,
      mfrnr                          as Manufacturer,
      
      // --- 3. Organization & Location ---
      werks                          as Plant,
      lgort                          as StorageLocation,
      kunnr                          as Customer, 
      emlif                          as Subcontractor, 
      lblkz                          as SupplierIsSubcontractor,

      // --- 4. Quantities & Units (Logic quy đổi chuẩn) ---
      /* This section configures Quantity Semantics, linking the numeric value 
         to its Unit of Measure to ensure correct formatting and conversion in the UI.
      */
      @Semantics.quantity.unitOfMeasure: 'Unit'
      menge                          as Quantity,
      meins                          as Unit, // Order Unit
      bprme                          as OrderPriceUnit,
      
      umrez                          as OrderItemQtyToBaseQtyNmrtr, 
      umren                          as OrderItemQtyToBaseQtyDnmntr, 
      
      bpumz                          as OrderPriceUnitToOrderUnitNmrtr,
      bpumn                          as OrdPriceUnitToOrderUnitDnmntr,

      // --- 5. Amounts & Prices ---
      /* This section configures Amount Semantics, linking prices and totals 
         to the Document Currency sourced from the Parent Header.
      */
      _PoHeader.DocumentCurrency     as DocumentCurrency,

      @Semantics.amount.currencyCode: 'DocumentCurrency'
      netpr                          as NetPrice, // Đơn giá
      @Semantics.quantity.unitOfMeasure: 'OrderPriceUnit'
      peinh                          as NetPriceQuantity, 
      @Semantics.amount.currencyCode: 'DocumentCurrency'
      netwr                          as NetAmount, 
      
      @Semantics.amount.currencyCode: 'DocumentCurrency'
      brtwr                          as GrossAmount, 
      
      @Semantics.amount.currencyCode: 'DocumentCurrency'
      navnw                          as NonDeductibleInputTaxAmount, 

      mwskz                          as TaxCode,
      txjcd                          as TaxJurisdiction, 

      // --- 6. Delivery & Invoice Control ---
      /* This section configures technical control flags to track delivery 
         completion, invoice status, and tolerance limits for over/under delivery.
      */
      loekz                          as DeletionIndicator,
      elikz                          as IsCompletelyDelivered, 
      erekz                          as IsFinallyInvoiced,     
      wepos                          as GoodsReceiptIsExpected,
      weunb                          as GoodsReceiptIsNonValuated,
      repos                          as InvoiceIsExpected,
      webre                          as InvoiceIsGoodsReceiptBased,
      kztlf                          as PartialDeliveryIsAllowed,
      uebto                          as OverdelivTolrtdLmtRatioInPct, 
      untto                          as UnderdelivTolrtdLmtRatioInPct, 
      uebtk                          as UnlimitedOverdeliveryIsAllowed, 
      
      // --- 7. Dates & Scheduling ---
      plifz                          as PlannedDeliveryDurationInDays,
      webaz                          as GoodsReceiptDurationInDays, 
      lewed                          as GoodsReceiptLatestCreationDate, 
      _ScheduleLine.eindt as DeliveryDate,

      // --- 8. References (PR, Contract, Quotation) ---
      banfn                          as PurchaseRequisition,
      bnfpo                          as PurchaseRequisitionItem,
      konnr                          as PurchaseContract,
      ktpnr                          as PurchaseContractItem,
      anfnr                          as SupplierQuotation,
      anfps                          as SupplierQuotationItem,
      
      // --- 9. Account Assignment ---
      knttp                          as AccountAssignmentCategory, // K, A, P...
      kostl                          as CostCenter,
      sakto                          as GLAccount,
//      AUFNR                          as OrderID, // Internal Order
      
      // --- 10. Weight & Volume ---
      @Semantics.quantity.unitOfMeasure: 'ItemWeightUnit'
      ntgew                          as ItemNetWeight,
      @Semantics.quantity.unitOfMeasure: 'ItemWeightUnit'
      brgew                          as ItemGrossWeight,
      gewei                          as ItemWeightUnit,
      
      @Semantics.quantity.unitOfMeasure: 'ItemVolumeUnit'
      volum                          as ItemVolume,
      voleh                          as ItemVolumeUnit,
      
/* This section exposes the defined associations to allow the Projection Layer 
         and UI annotations to access descriptive master data.
      */
      // --- 11. Associations Exposed ---
      _PoHeader,
      _Product,
      _Plant,
      _StorageLocation,
      _MaterialGroup,
      _OrderUnit,
      _Currency
}
where
   loekz <> 'L'


