@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
@UI.textArrangement: #TEXT_ONLY
@EndUserText.label: 'UI for PO Supplier Detail ALP'

define view entity ZC_PO_ALP_SUPPLIER
  as select from ZI_PO_ALP_SUPPLIER
{
      @UI.lineItem:       [{ position: 10, label: 'PO Number' }]
      @UI.identification: [{ position: 10, label: 'PO Number' }]
  key PoNumber,

      @UI.lineItem:       [{ position: 20, label: 'Item' }]
      @UI.identification: [{ position: 20, label: 'Item' }] 
  key PoItem,

      @UI.lineItem:       [{ position: 30, label: 'Supplier' }]
      @UI.selectionField: [{ position: 10 }]
      @ObjectModel.text.element: ['SupplierName']
      @Consumption.semanticObject: 'Supplier'
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_PO_SUPPLIER_VH', element: 'Supplier' },
        additionalBinding: [
          { localElement: 'CompanyCode',  element: 'CompanyCode',  usage: #FILTER_AND_RESULT },
          { localElement: 'SupplierName', element: 'SupplierName', usage: #RESULT }
        ]
      }]
      Supplier,

      @EndUserText.label: 'Supplier Name'
      SupplierName,

      @UI.lineItem:       [{ position: 40, label: 'Company Code' }]
      @ObjectModel.text.element: ['CompanyName']
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CompanyCode', element: 'CompanyCode' } }]
      @Consumption.semanticObject: 'CompanyCode'
      CompanyCode,

      @EndUserText.label: 'Company Name'
      CompanyName,

      @UI.lineItem:       [{ position: 80, label: 'Purch. Group' }]
      @UI.selectionField: [{ position: 60 }]
      @ObjectModel.text.element: ['PurchGroupName']
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'I_PurchasingGroup', element: 'PurchasingGroup' }
      }]
      PurchasingGroup,

      @UI.hidden: true
      PurchGroupName,

      @UI.lineItem:       [{ position: 100, label: 'Plant' }]
      @EndUserText.label: 'Plant'
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'I_Plant', element: 'Plant' },
        presentationVariantQualifier: 'PVByPlant'
      }]
      Plant,

      @UI.lineItem: [{ position: 110, label: 'Purchase Org' }]
      PurchaseOrg,

      @UI.lineItem: [{ position: 130, label: 'Storage Location' }]
      StorageLocation,

      @UI.lineItem:       [{ position: 50, label: 'Created Date' }]
      @UI.selectionField: [{ position: 30 }]
      @Consumption.filter: { selectionType: #INTERVAL, multipleSelections: false }
      CreationDate,

      @UI.lineItem:       [{ position: 60, label: 'Material' }]
      @UI.selectionField: [{ position: 40 }]
      @ObjectModel.text.element: ['ProductName']
      @Consumption.valueHelpDefinition: [{
       entity: { name: 'ZI_PO_MATERIAL_VH', element: 'Material' },
        additionalBinding: [
         { localElement: 'ProductName', element: 'MaterialDescription', usage: #RESULT }
        ]
      }]
      Material,

      @EndUserText.label: 'Material Description'
      ProductName,

      @UI.lineItem:       [{ position: 70, label: 'PO Type' }]
      @UI.selectionField: [{ position: 50 }]
      @EndUserText.label: 'Purchase Order Type'
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_PO_TYPE_VH', element: 'PoType' }
      }]
      PoType,

      @UI.lineItem:       [{ position: 90, label: 'Created By' }]
      @UI.selectionField: [{ position: 70 }]
      @EndUserText.label: 'Created By'
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_126_CREATEDBY_VH', element: 'CreatedBy' },
        additionalBinding: [
          { localElement: 'CreatedBy', element: 'CreatedBy', usage: #FILTER_AND_RESULT }
        ]
      }]
      CreatedBy,

      @UI.lineItem: [{ position: 120, label: 'Release Status' }]
      ReleaseStatus,

      @UI.selectionField: [{ position: 90 }]
      @EndUserText.label: 'Quick Filter (Period)'
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_TIME_VH', element: 'PeriodText' } }]
      TimePeriodCategory,

      @UI.hidden: true
      PoYear,

      @UI.hidden: true
      PoMonth,

      @Aggregation.default: #SUM
      @Semantics.amount.currencyCode: 'Currency'
      @UI.lineItem: [{ position: 140, label: 'Total Amount' }]
      TotalAmount,

      @Semantics.quantity.unitOfMeasure: 'Unit'
      //@UI.lineItem: [{ position: 150, label: 'Total Quantity' }]
      TotalQuantity,

      VolumeUnit,

      @Aggregation.default: #SUM
      @Semantics.quantity.unitOfMeasure: 'Unit'
      @UI.lineItem: [{ position: 145, label: 'Total Volume' }]
      TotalVolume,

      @Consumption.filter.defaultValue: 'VND'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Currency', element: 'Currency' } }]
      @EndUserText.label: 'Currency'
      @Consumption.semanticObject: 'Currency'
      Currency,

      Unit
}
