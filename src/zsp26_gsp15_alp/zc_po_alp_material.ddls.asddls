@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@Search.searchable: true
@EndUserText.label: 'Consumption View for PO Material Detail ALP'
@Metadata.allowExtensions: true

define view entity ZC_PO_ALP_MATERIAL
  as select from ZI_PO_ALP_MATERIAL
{
      @AnalyticsDetails.query.axis: #ROWS
      @UI.lineItem: [{ position: 10, label: 'Material' }]
      @UI.selectionField: [{ position: 10 }]    
      @EndUserText.label: 'Material'
      @Consumption.valueHelpDefinition: [{
          entity: { name: 'ZI_PO_MATERIAL_VH', element: 'Material' },
          additionalBinding: [{ localElement: 'ProductName', element: 'MaterialDescription', usage: #RESULT }]
        }]
  key Material,
  
      @UI.lineItem: [{ position: 50, label: 'Plant' }]
      @UI.selectionField: [{ position: 50 }]    
      @EndUserText.label: 'Plant'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Plant', element: 'Plant' } }]
  key Plant,

      @UI.lineItem: [{ position: 55, label: 'Company Code' }]
      @EndUserText.label: 'Company Code'
  key CompanyCode,

      @UI.hidden: true 
  key MaterialGroup,

      @UI.lineItem:       [{ position: 20, label: 'PO Type' }]
      @UI.selectionField: [{ position: 20 }]   
      @EndUserText.label: 'Purchase Order Type'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_TYPE_VH', element: 'PoType' } }]
      PurchaseOrderType,

      @UI.lineItem: [{ position: 30, label: 'Material Description' }]
      @UI.selectionField: [{ position: 30 }]
      @EndUserText.label: 'Material Description'
      @Search: { defaultSearchElement: true, fuzzinessThreshold: 0.8 }
      ProductName,


      MaterialType,

      @UI.lineItem: [{ position: 60, label: 'Purchasing Group' }]
      @UI.selectionField: [{ position: 60 }]    // Sẽ hiện filter
      @EndUserText.label: 'Purchasing Group'
      PurchasingGroup,

      @UI.lineItem: [{ position: 65, label: 'Created On' }]
      @EndUserText.label: 'Created On'
      CreationDate,

      @UI.lineItem: [{ position: 70, label: 'Created By' }]
      @UI.selectionField: [{ position: 70 }]   
      CreatedBy,

      @UI.selectionField: [{ position: 80 }]    
      @EndUserText.label: 'Quick Filter (Period)'
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_TIME_VH', element: 'PeriodText' } }]
      TimePeriodCategory,

      Unit,
      Currency,
      Vendor,

      @UI.lineItem: [{ position: 90, label: 'Total Volume' }]
      @Aggregation.default: #SUM
      @Semantics.quantity.unitOfMeasure: 'Unit'
      TotalVolume,

      @UI.lineItem: [{ position: 100, label: 'Item Count' }]
      @Aggregation.default: #SUM
      ItemCount
}

