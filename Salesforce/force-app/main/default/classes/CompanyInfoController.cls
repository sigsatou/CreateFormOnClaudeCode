public with sharing class CompanyInfoController {

    private static final String TEMPLATE_NAME = 'Get_Company_Info';

    @AuraEnabled
    public static String getCompanyInfo(String companyName) {
        if (String.isBlank(companyName)) {
            AuraHandledException e = new AuraHandledException('会社名を入力してください。');
            e.setMessage('会社名を入力してください。');
            throw e;
        }

        try {
            Map<String, ConnectApi.WrappedValue> inputParams = new Map<String, ConnectApi.WrappedValue>();

            ConnectApi.WrappedValue companyNameValue = new ConnectApi.WrappedValue();
            companyNameValue.value = companyName;
            inputParams.put('Input:companyName', companyNameValue);

            ConnectApi.EinsteinPromptTemplateGenerationsInput templateInput =
                new ConnectApi.EinsteinPromptTemplateGenerationsInput();
            templateInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
            templateInput.additionalConfig.applicationName = 'PromptBuilderPreview';
            templateInput.isPreview = false;
            templateInput.inputParams = inputParams;

            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation result =
                ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                    TEMPLATE_NAME,
                    templateInput
                );

            return result.generations[0].text;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException('企業情報の取得に失敗しました: ' + e.getMessage());
            ahe.setMessage('企業情報の取得に失敗しました: ' + e.getMessage());
            throw ahe;
        }
    }
}
