<#-- Inscription (maquette US02). Les champs viennent du profil utilisateur du realm ; l'e-mail est affiché
     après le prénom et le nom, puis le mot de passe. -->
<#import "template.ftl" as layout>
<#import "user-profile-commons.ftl" as profil>
<@layout.registrationLayout displayMessage=messagesPerField.exists('global'); section>
    <#if section = "header">
        ${msg("registerTitle")}
    <#elseif section = "form">
        <p class="cc-sous-titre">${msg("ccInscriptionSousTitre")}</p>

        <form id="kc-register-form" action="${url.registrationAction}" method="post">
            <#list profile.attributes?filter(a -> a.name != 'email' && a.name != 'locale') as attribut>
                <@champProfil attribut=attribut/>
            </#list>
            <#list profile.attributes?filter(a -> a.name == 'email') as attribut>
                <@champProfil attribut=attribut/>
            </#list>

            <#if passwordRequired??>
                <@champMotDePasse nom="password" libelle=msg("password") aide=msg("ccMotDePasseAide")/>
                <@champMotDePasse nom="password-confirm" libelle=msg("passwordConfirm")/>
            </#if>

            <input class="${properties.kcButtonClass!} ${properties.kcButtonPrimaryClass!}" type="submit" value="${msg("doRegister")}"/>
        </form>

        <p class="cc-liens"><a href="${url.loginUrl}">${kcSanitize(msg("backToLogin"))?no_esc}</a></p>
        <script type="module" src="${url.resourcesPath}/js/passwordVisibility.js"></script>
    </#if>
</@layout.registrationLayout>

<#macro champProfil attribut>
    <div class="${properties.kcFormGroupClass!}">
        <label for="${attribut.name}" class="${properties.kcLabelClass!}">${advancedMsg(attribut.displayName!'')}</label>
        <@profil.inputFieldByType attribute=attribut/>
        <@erreurChamp nom=attribut.name/>
    </div>
</#macro>

<#macro champMotDePasse nom libelle aide="">
    <div class="${properties.kcFormGroupClass!}">
        <label for="${nom}" class="${properties.kcLabelClass!}">${libelle}</label>
        <div class="${properties.kcInputGroup!}" dir="ltr">
            <input type="password" id="${nom}" class="${properties.kcInputClass!}" name="${nom}" autocomplete="new-password"
                   <#if aide?has_content>aria-describedby="aide-${nom}"</#if>
                   <#if messagesPerField.existsError(nom)>aria-invalid="true"</#if>/>
            <button class="${properties.kcFormPasswordVisibilityButtonClass!}" type="button"
                    aria-label="${msg('showPassword')}" aria-controls="${nom}" data-password-toggle
                    data-icon-show="${properties.kcFormPasswordVisibilityIconShow!}" data-icon-hide="${properties.kcFormPasswordVisibilityIconHide!}"
                    data-label-show="${msg('showPassword')}" data-label-hide="${msg('hidePassword')}">
                <i class="${properties.kcFormPasswordVisibilityIconShow!}" aria-hidden="true"></i>
            </button>
        </div>
        <@erreurChamp nom=nom/>
        <#if aide?has_content>
            <span id="aide-${nom}" class="cc-aide">${aide}</span>
        </#if>
    </div>
</#macro>

<#macro erreurChamp nom>
    <#if messagesPerField.existsError(nom)>
        <span id="input-error-${nom}" class="${properties.kcInputErrorMessageClass!}" aria-live="polite">
            ${kcSanitize(messagesPerField.get(nom))?no_esc}
        </span>
    </#if>
</#macro>
