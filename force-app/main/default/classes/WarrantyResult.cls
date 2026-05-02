global class WarrantyResult {

    @InvocableVariable(label='Warranty Number' description='Asset Warranty Number' required=false)
    global String warrantyNumber;

    @InvocableVariable(label='Warranty Term' description='Warranty Term Name' required=false)
    global String warrantyTerm;

    @InvocableVariable(label='Warranty Id' description='Asset Warranty Record Id' required=false)
    global String warrantyId;

    @InvocableVariable(label='Asset Id' description='Asset Record Id' required=false)
    global String assetId;

}