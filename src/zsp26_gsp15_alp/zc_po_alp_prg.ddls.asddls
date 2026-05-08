@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@Search.searchable: true
@EndUserText.label: 'Consumption View for Purchase Group Detail ALP'
@Metadata.allowExtensions: true


define view entity ZC_PO_ALP_PRG
  as select from ZI_PO_ALP_PRG
{
      @UI.lineItem: [{ position: 5, label: 'Purchase Order' }]
      @EndUserText.label: 'Purchase Order'
  key PurchaseOrder,

      @UI.lineItem: [{ position: 6, label: 'Purchase Order Item' }]
      @EndUserText.label: 'Purchase Order Item'
  key PurchaseOrderItem,

      @UI.lineItem: [{ position: 10, label: 'Supplier' }]
      @UI.selectionField: [{ position: 10 }]
      @EndUserText.label: 'Supplier'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Supplier', element: 'Supplier' } }]
  key Supplier,

      @UI.lineItem: [{ position: 80, label: 'Company Code' }]
      @UI.selectionField: [{ position: 80 }]
      @EndUserText.label: 'Company Code'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CompanyCode', element: 'CompanyCode' } }]
  key CompanyCode,

      @UI.lineItem: [{ position: 20, label: 'Created On' }]
      @UI.selectionField: [{ position: 20 }]
      @EndUserText.label: 'Created On'
      CreationDate,

      @UI.lineItem: [{ position: 30, label: 'Material' }]
      @UI.selectionField: [{ position: 30 }]
      @EndUserText.label: 'Material'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_MATERIAL_VH', element: 'Material' } }]
      Material,

      @UI.lineItem: [{ position: 40, label: 'PO Type' }]
      @UI.selectionField: [{ position: 40 }]
      @EndUserText.label: 'Purchase Order Type'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_TYPE_VH', element: 'PoType' } }]
      PurchaseOrderType,

      @UI.lineItem: [{ position: 50, label: 'Purchasing Group' }]
      @UI.selectionField: [{ position: 50 }]
      @EndUserText.label: 'Purchasing Group'
      @Search: { defaultSearchElement: true, fuzzinessThreshold: 0.8 }
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_PurchasingGroup', element: 'PurchasingGroup' } }]
      PurchasingGroup,

      @UI.lineItem: [{ position: 70, label: 'Created By' }]
      @UI.selectionField: [{ position: 60 }]
      @EndUserText.label: 'Created By'
      CreatedBy,

      @UI.lineItem: [{ position: 80, label: 'Currency' }]
      @UI.selectionField: [{ position: 70 }]
      @EndUserText.label: 'Currency'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Currency', element: 'Currency' } }]
      Currency,

      @UI.selectionField: [{ position: 85 }]
      @EndUserText.label: 'Quick Filter (Period)'
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_TIME_VH', element: 'PeriodText' } }]
      TimePeriodCategory,

      @UI.lineItem: [{ position: 90, label: 'PO Count' }]
      @EndUserText.label: 'PO Count'
      @Aggregation.default: #SUM
      POCount,

      @UI.lineItem: [{ position: 100, label: 'Net Amount' }]
      @EndUserText.label: 'Net Amount'
      @Semantics.amount.currencyCode: 'Currency'
      @Aggregation.default: #SUM
      NetAmount,

      @UI.lineItem: [{ position: 110, label: 'Approved Count' }]
      @EndUserText.label: 'Approved Count'
      @Aggregation.default: #SUM
      ApprovedCount,

      @UI.lineItem: [{ position: 120, label: 'Quantity' }]
      @EndUserText.label: 'Quantity'
      @Semantics.quantity.unitOfMeasure: 'Unit'
      @Aggregation.default: #SUM
      Quantity,

      @UI.hidden: true
      Unit
}
