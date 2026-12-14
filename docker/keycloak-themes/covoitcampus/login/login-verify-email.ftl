<#-- Vérification de l'adresse e-mail (maquette US02). L'avertissement de Keycloak répète le texte de la page :
     on ne montre que les erreurs. -->
<#import "template.ftl" as layout>
<@layout.registrationLayout displayMessage=(message?has_content && message.type != 'warning'); section>
    <#if section = "header">
        ${msg("emailVerifyTitle")}
    <#elseif section = "form">
        <p class="instruction">${msg("emailVerifyInstruction1", verifyEmail!user.email)}</p>
        <p class="instruction">${msg("emailVerifyInstruction2")}</p>

        <a class="${properties.kcButtonClass!} ${properties.kcButtonPrimaryClass!}" href="${url.loginRestartFlowUrl}">${msg("ccRetourConnexion")}</a>
        <p class="cc-liens"><a href="${url.loginAction}">${msg("emailVerifyResend")}</a></p>
    </#if>
</@layout.registrationLayout>
