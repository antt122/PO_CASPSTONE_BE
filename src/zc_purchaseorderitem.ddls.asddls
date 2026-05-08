@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Order Item'
@Metadata.allowExtensions: true
@Search.searchable: true


define view entity ZC_PurchaseOrderItem
  as projection on ZI_PurchaseOrderItemTP
{
      @Search.defaultSearchElement: true
  key PoNumber,
  key PoItem,

      // --- 1. Product Info ---
      @Search.defaultSearchElement: true
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Product', element: 'Product' } }]
      Material,

      @Search.defaultSearchElement: true
      ShortText,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_MaterialGroup', element: 'MaterialGroup' } }]
      MaterialGroup,

      SupplierMaterialNumber,
      ManufacturerPartNmbr,
      Manufacturer,

      // --- 2. Organization & Location ---
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Plant', element: 'Plant' } }]
      Plant,
      @Consumption.valueHelpDefinition: [{ 
          entity: { name: 'I_StorageLocation', element: 'StorageLocation' },
          additionalBinding: [{ localElement: 'Plant', element: 'Plant' }] 
      }]
      StorageLocation,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Customer', element: 'Customer' } }]
      Customer,
      
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Supplier', element: 'Supplier' } }]
      Subcontractor,
      
      SupplierIsSubcontractor,

      // --- 3. Quantities & Units ---
      Quantity,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_UnitOfMeasure', element: 'UnitOfMeasure' } }]
      Unit,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_UnitOfMeasure', element: 'UnitOfMeasure' } }]
      OrderPriceUnit,

      // Các tỷ lệ quy đổi (Thường ẩn trên UI chính, nhưng cần để tính toán)
      OrderItemQtyToBaseQtyNmrtr,
      OrderItemQtyToBaseQtyDnmntr,
      OrderPriceUnitToOrderUnitNmrtr,
      OrdPriceUnitToOrderUnitDnmntr,

      // --- 4. Amounts & Prices ---
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Currency', element: 'Currency' } }]
      DocumentCurrency,

      NetPrice,
      NetPriceQuantity,
      NetAmount,
      GrossAmount,
      NonDeductibleInputTaxAmount,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_TaxCode', element: 'TaxCode' } }]
      TaxCode,
      
      TaxJurisdiction,

      // --- 5. Delivery & Invoice Control (Status Flags) ---
      DeletionIndicator,
      IsCompletelyDelivered,
      IsFinallyInvoiced,
      GoodsReceiptIsExpected,
      GoodsReceiptIsNonValuated,
      InvoiceIsExpected,
      InvoiceIsGoodsReceiptBased,
      PartialDeliveryIsAllowed,
      
      OverdelivTolrtdLmtRatioInPct,
      UnderdelivTolrtdLmtRatioInPct,
      UnlimitedOverdeliveryIsAllowed,

      // --- 6. Dates ---
      PlannedDeliveryDurationInDays,
      GoodsReceiptDurationInDays,
      GoodsReceiptLatestCreationDate,
      DeliveryDate,

      // --- 7. References ---
      PurchaseRequisition,
      PurchaseRequisitionItem,
      PurchaseContract,
      PurchaseContractItem,
      SupplierQuotation,
      SupplierQuotationItem,

      // --- 8. Account Assignment ---
      // Value Help Account Assignment Category (K, A, P...)
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_AccountAssignmentCategory', element: 'AccountAssignmentCategory' } }]
      AccountAssignmentCategory,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CostCenter', element: 'CostCenter' } }]
      CostCenter,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_GLAccount', element: 'GLAccount' } }]
      GLAccount,


      // --- 9. Weight & Volume ---
      ItemNetWeight,
      ItemGrossWeight,
      ItemWeightUnit,
      ItemVolume,
      ItemVolumeUnit,

      /* Associations: Redirect về Parent ZC */
      _PoHeader : redirected to parent ZC_PurchaseOrder
}
