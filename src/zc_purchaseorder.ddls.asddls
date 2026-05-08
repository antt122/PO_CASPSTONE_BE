@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Manage Purchase Orders'
@Metadata.allowExtensions: true
@Search.searchable: true 
@ObjectModel.semanticKey: ['PoNumber']

define root view entity ZC_PurchaseOrder
  provider contract transactional_query
  as projection on ZI_PurchaseOrderTP
{
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.9
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PurchaseOrderTP', element: 'PoNumber' } }]
  key PoNumber,

      // --- Organization ---
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CompanyCode', element: 'CompanyCode' } }]
      CompanyCode,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_PurchasingOrganization', element: 'PurchasingOrganization' } }]
      PurchOrg,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_PurchasingGroup', element: 'PurchasingGroup' } }]
      PurchGroup,

      // --- Type ---
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_PurchasingDocumentType', element: 'PurchasingDocumentType' } }]
      PoType,

      // --- Admin & Dates ---
      CreatedDate,
      CreatedBy,
      PoDate,

      // --- Partner ---
      @Search.defaultSearchElement: true
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Supplier', element: 'Supplier' } }]
      Supplier,

      // --- Status & Release ---
      DeletionIndicator,    // Cờ xóa
      ProcessingStatus,     // Trạng thái xử l
      ReleaseCode,          // Mã phê duyệt (Release Indicator/Code)

      // --- Finance ---
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Currency', element: 'Currency' } }]
      DocumentCurrency,     // Loại tiền tệ

      // --- System & Delivery ---
      DeliveryDate,
      @Semantics.systemDateTime.lastChangedAt: true
      LocalLastChangedAt,

      /* Associations: Redirect về các View con */
      _PoItem      : redirected to composition child ZC_PurchaseOrderItem,
      _PoChangeLog : redirected to composition child ZC_PURCHASEORDERLOGTP,
      _Attachment  : redirected to composition child ZC_PurchaseOrder_Attach,
      _PoText      : redirected to composition child ZC_PurchaseOrder_Text
}
