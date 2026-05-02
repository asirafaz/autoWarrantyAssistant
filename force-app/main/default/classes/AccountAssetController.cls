// AccountAssetController.cls
public with sharing class AccountAssetController {

    @AuraEnabled(cacheable=true)
    public static List<Asset> getAssetsByAccount(Id accountId) {
        return [
            SELECT Id,
                   Name,
                   Status,
                   SerialNumber,
                   InstallDate,
                   PurchaseDate,
                   UsageEndDate,
                   Quantity,
                   Price,
                   Description,
                   AccountId,
                   Product2Id,
                   Product2.Name
            FROM   Asset
            WHERE  AccountId = :accountId
            ORDER  BY InstallDate DESC NULLS LAST
            LIMIT  50
        ];
    }
}