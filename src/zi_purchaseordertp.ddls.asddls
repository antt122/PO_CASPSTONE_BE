@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'Purchase Order Interface'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: {serviceQuality: #C, sizeCategory: #L, dataClass: #MASTER}
@ObjectModel.semanticKey: ['PoNumber']

define root view entity ZI_PurchaseOrderTP
  as select from ekko
      inner join ZI_PO_WithActiveItems as act
      on act.PoNumber = ekko.ebeln
      
  composition [0..*] of ZI_PurchaseOrderItemTP   as _PoItem
  composition [0..*] of ZI_PurchaseOrderLogTP    as _PoChangeLog
  composition [0..*] of ZI_PurchaseOrderAttachTP as _Attachment
  composition [0..*] of ZI_PurchaseOrderTextTP   as _PoText
  
  // Associations
  association [0..1] to I_Supplier          as _Supplier       on $projection.Supplier = _Supplier.Supplier
  association [0..1] to ZI_PO_FirstDelivery as _FirstDelivery  on $projection.PoNumber = _FirstDelivery.PoNumber
{
  key ekko.ebeln                           as PoNumber,
      
      // Organization
      ekko.bukrs                           as CompanyCode,
      ekko.ekorg                           as PurchOrg,
      ekko.ekgrp                           as PurchGroup,
      
      // Type 
      ekko.bsart                           as PoType,
      
      // Admin Data
      ekko.aedat                           as CreatedDate,
      ekko.ernam                           as CreatedBy,
      ekko.bedat                           as PoDate,            
      
      // Partner
      ekko.lifnr                           as Supplier,
      
      // Status & Release
      ekko.loekz                           as DeletionIndicator,
      ekko.procstat                        as ProcessingStatus,  
      ekko.frgke                           as ReleaseCode,     
      
      ekko.waers                           as DocumentCurrency,
      ekko.zterm                           as PaymentTerms,
      ekko.knumv                           as PricingDocument,   


      
      // Delivery (Mapped for UI Mass Update & Line Item)
      _FirstDelivery.FirstDeliveryDate     as DeliveryDate,
      
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      ekko.lastchangedatetime              as LocalLastChangedAt,

      // Compositions & Exposed Associations
      _PoItem,
      _PoChangeLog,
      _Attachment,
      _PoText,
      _Supplier
}
where ekko.bsart = 'ZDPO' or ekko.bsart = 'ZIPO'
