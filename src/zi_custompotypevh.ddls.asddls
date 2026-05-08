@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help for  Custom PO Type'
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_CustomPoTypeVH
  as select from I_PurchasingDocumentType
{
      @ObjectModel.text.element: ['PurchasingDocumentTypeName']
  key PurchasingDocumentType
}
where PurchasingDocumentType = 'ZDPO' 
   or PurchasingDocumentType = 'ZIPO'
