    @AccessControl.authorizationCheck: #NOT_REQUIRED
    @EndUserText.label: 'Search help po note'
    @Search.searchable: true
    define view entity ZI_PoTextVH
      as select from    ttxid
        left outer join ttxit on  ttxid.tdobject = ttxit.tdobject
                              and ttxid.tdid     = ttxit.tdid
                              and ttxit.tdspras  = $session.system_language
    {
    
          @UI.lineItem:       [ { position: 10, label: 'Text ID' } ]       // 1. Text ID lên đầu
          @UI.selectionField: [ { position: 10 } ]
          @ObjectModel.text.element: ['Description']
          @Search.defaultSearchElement: true
      key ttxid.tdid     as TextId,
    
          @UI.lineItem:       [ { position: 20, label: 'Description' } ]   // 2. Description ở giữa
          @Semantics.text: true
          @Search.defaultSearchElement: true
          ttxit.tdtext   as Description,
    
          @UI.lineItem:       [ { position: 30, label: 'Text Object' } ]   // 3. Text Object xuống cuối
          @UI.selectionField: [ { position: 20 } ]
          @Search.defaultSearchElement: true
          ttxid.tdobject as TextObject
    }
    where
         ttxid.tdobject = 'EKKO'
      or ttxid.tdobject = 'EKPO'
