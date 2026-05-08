@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
@UI.textArrangement: #TEXT_ONLY

@EndUserText.label: 'UI for Overview Page'


// g Presentation Variants ---
@UI.presentationVariant: [
  { qualifier: 'default',       maxItems: 15, sortOrder: [{ by: 'ItemNetAmount', direction: #DESC }], visualizations: [{ type: #AS_LINEITEM }] },
  { qualifier: 'PVBySupplier',  maxItems: 10, sortOrder: [{ by: 'ItemNetAmount', direction: #DESC }], visualizations: [{ type: #AS_CHART, qualifier: 'ChartBySupplier' }] },
  { qualifier: 'PVByPurchGroup',maxItems: 10, sortOrder: [{ by: 'POCount', direction: #DESC }], visualizations: [{ type: #AS_CHART, qualifier: 'ChartByPurchGroup' }] },
  { qualifier: 'PVByMaterial',  maxItems: 10, sortOrder: [{ by: 'ItemNetAmount', direction: #DESC }], visualizations: [{ type: #AS_CHART, qualifier: 'ChartByMaterial' }] }
]
 

// Chart Definitions ---
@UI.chart: [
{ qualifier: 'ChartBySupplier',  title: 'Top Suppliers',            chartType: #COLUMN,
  dimensions: ['Supplier'],      measures: ['ItemNetAmount','ItemQuantity'],
  dimensionAttributes: [{ dimension: 'Supplier',    role: #CATEGORY }],
  measureAttributes:   [{ measure: 'ItemNetAmount',   role: #AXIS_1 },{measure: 'ItemQuantity' , role : #AXIS_1}] },
    { qualifier: 'ChartByMaterial',  title: 'Chart By Materials',            chartType: #DONUT,
      dimensions: ['ProductName'],   measures: ['ItemQuantity'],
      dimensionAttributes: [{ dimension: 'ProductName', role: #CATEGORY }],
      measureAttributes:   [{ measure: 'ItemQuantity',   role: #AXIS_1 }] },
    { qualifier: 'ChartByPurchGroup',title: 'PO Items by Purchasing Group',    chartType: #DONUT,
      dimensions: ['PurchasingGroup'],    measures: ['POCount'],
      dimensionAttributes: [{ dimension: 'PurchasingGroup',  role: #CATEGORY }],
      measureAttributes:   [{ measure: 'POCount',   role: #AXIS_1 }] }
]

define view entity ZC_PO_OVP
  as select from ZI_PO_OVP
{
     
  key PoNumber as PurchaseOrder,

      // Navigation for Card Chart (Open App Analytics)
      @UI.identification: [{
          type: #FOR_INTENT_BASED_NAVIGATION,
          semanticObject: 'ZSO_PO_F15200',
          semanticObjectAction: 'display',
          label: 'Analyze details'
      },

      {
              qualifier: 'NavMaterial',
              type: #FOR_INTENT_BASED_NAVIGATION,
              semanticObject: 'ZSO_PO_F15500',
              semanticObjectAction: 'display',
              label: 'Analyze Material'
          },
             {
              qualifier: 'NavPurchasingGroup',
              type: #FOR_INTENT_BASED_NAVIGATION,
              semanticObject: 'ZSO_PO_F15600',
              semanticObjectAction: 'display',
              label: 'Analyze Purchasing Group'
          }
      ]
  key PoItem,

     // @UI.selectionField: [{ position: 5 }]
      @EndUserText.label: 'PO Year'
      @Consumption.valueHelpDefinition: [{
          entity: { name: 'ZI_PO_YEAR_VH', element: 'PoYear' }
      }]
      @Consumption.filter:{selectionType: #SINGLE, multipleSelections: false }
      PoYear,
      @UI.hidden: true
      PoMonth,

      MonthYear,

      // --- 1. Filter: Supplier --- 
      @UI.lineItem: [{ position: 20 }]
      @UI.selectionField: [{ position: 10 }]
      @Consumption.valueHelpDefinition: [{
          entity: { name: 'ZI_PO_SUPPLIER_VH', element: 'Supplier' },
          additionalBinding: [
            { localElement: 'CompanyCode', element: 'CompanyCode', usage: #FILTER_AND_RESULT },
            { localElement: 'SupplierName', element: 'SupplierName', usage: #RESULT }
          ]
      }]
      @ObjectModel.text.element: [ 'SupplierName' ]
      Supplier,
    
      @EndUserText.label: 'Supplier Name'
      SupplierName,


      @ObjectModel.text.element: [ 'CompanyName' ]
      @Consumption.filter.defaultValue: 'SE00'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CompanyCode', element: 'CompanyCode' } }]
      @Consumption.semanticObject: 'CompanyCode'
      CompanyCode,

      @EndUserText.label: 'Company Name'
      CompanyName,


      @EndUserText.label: 'Purchase Org'

      PurchaseOrg,


      @Aggregation.default: #SUM
      @UI.lineItem: [{ position: 30 }]
      @Semantics.amount.currencyCode: 'Currency'
      @EndUserText.label: 'Total Amount'
      ItemNetAmount,

      //  Filter: Created Date 
      @UI.lineItem: [{ position: 40 }]
      @UI.selectionField: [{ position: 20 }]
      @EndUserText.label: 'Created Date'
      @Consumption.filter:{ selectionType: #INTERVAL, multipleSelections: false }
      CreationDate,

      // Filter: Quick Filter (Period)
      @UI.lineItem: [{ position: 41 }]
      @UI.selectionField: [{ position: 30 }]
      @EndUserText.label: 'Quick Filter (Period)'
      @Consumption.filter:{ selectionType: #SINGLE, multipleSelections: false }
      @Consumption.valueHelpDefinition: [{ entity:{ name: 'ZI_PO_TIME_VH', element: 'PeriodText' } }]
      TimePeriodCategory,

      // Filter: Material 
      @UI.lineItem: [{ position: 50 }]
      @UI.selectionField: [{ position: 40 }]
      @EndUserText.label: 'Material'
      @ObjectModel.text.element: ['ProductName']
  @Consumption.valueHelpDefinition: [{
          entity: { 
            name: 'I_MaterialVH',
            element: 'Material' 
          }
      }]
      Material,

      @UI.hidden: true
      @EndUserText.label: 'Product Name'
      ProductName,

      // Filter: PO Type 
      @UI.lineItem: [{ position: 70 }]
      @UI.selectionField: [{ position: 50 }]
      @EndUserText.label: 'Purchase Order Type'
      @Consumption.valueHelpDefinition: [{
          entity: { name: 'ZI_PO_TYPE_VH', element: 'PoType' }
      }]
      PoType,

      // Filter: Created By
      @UI.lineItem: [{ position: 80 }]
      @UI.selectionField: [{ position: 60 }]
      @EndUserText.label: 'Created By'
      @Consumption.valueHelpDefinition: [{
          entity: { name: 'ZI_126_CREATEDBY_VH', element: 'CreatedBy' },
          additionalBinding: [
            { localElement: 'CreatedBy', element: 'CreatedBy', usage: #FILTER_AND_RESULT }
          ]
      }]
      CreatedBy,
 
      //  Filter: Purchasing Group 
      @UI.lineItem: [{ position: 90 }]
      @UI.selectionField: [{ position: 70 }]
      @EndUserText.label: 'Purchasing Group'
      @ObjectModel.text.element: [ 'PurchGroupName' ]
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_PurchasingGroup', element: 'PurchasingGroup' } }]
      PurchasingGroup,

      @UI.hidden: true
      PurchGroupName,
      
      @UI.lineItem: [{ position: 100 }]
      @EndUserText.label: 'Release Status'
      ReleaseStatus,

      @UI.lineItem: [{ position: 110 }]
      @EndUserText.label: 'Storage Location'
      StorageLocation,


      @Semantics.quantity.unitOfMeasure: 'Unit'
      @Aggregation.default: #SUM
      @EndUserText.label: 'Total Volume'
      ItemQuantity,


      @Consumption.filter.defaultValue: 'VND'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Currency', element: 'Currency' } }]
      @EndUserText.label: 'Currency'
  
    
      Currency,
      
      @Consumption.filter.defaultValue: 'EA'
      Unit,

      POCount  
}
