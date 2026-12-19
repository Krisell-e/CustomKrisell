--Swampnemic Meiosis
--Mágica Rápida
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Invoca por Fusión 1 Monstruo de Fusión desde tu Deck Extra,
         usando monstruos en tu mano o Campo como Materiales de Fusión.
         Si el monstruo Invocado es Aqua, también puedes usar cartas equipadas
         a monstruos que controles como Materiales de Fusión,
         y son tratadas como monstruos Aqua de Nivel 3. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_FUSION_SUMMON)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetTarget(s.fustg)
    e1:SetOperation(s.fusop)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Si un Monstruo de Fusión que controlas es destruido
         en batalla o por efecto de una carta de tu oponente, mientras esta carta está en tu Cementerio:
         puedes añadir esta carta a tu mano. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_TOHAND)
    e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
    e2:SetCode(EVENT_DESTROYED)
    e2:SetProperty(EFFECT_FLAG_DELAY+EFFECT_FLAG_DAMAGE_STEP)
    e2:SetRange(LOCATION_GRAVE)
    e2:SetCondition(s.thcon)
    e2:SetTarget(s.thtg)
    e2:SetOperation(s.thop)
    c:RegisterEffect(e2)
end

-- ============================================
-- EFECTO 1: Invocación por Fusión con materiales equipados
-- ============================================

function s.matfilter(c,e)
    return c:IsCanBeFusionMaterial() and not c:IsImmuneToEffect(e)
end

function s.fusfilter(c,e,tp,mg,chkf)
    return c:IsType(TYPE_FUSION) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_FUSION,tp,false,false)
        and c:CheckFusionMaterial(mg,nil,chkf)
end

-- Target
function s.fustg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        local chkf=tp
        local mg=Duel.GetFusionMaterial(tp):Filter(s.matfilter,nil,e)
        return Duel.IsExistingMatchingCard(s.fusfilter,tp,LOCATION_EXTRA,0,1,nil,e,tp,mg,chkf)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end

-- Operation
function s.fusop(e,tp,eg,ep,ev,re,r,rp)
    local chkf=tp

    -- Materiales normales (mano y campo)
    local mg1=Duel.GetFusionMaterial(tp):Filter(s.matfilter,nil,e)

    -- Obtener cartas equipadas a monstruos que controles
    local eqg=Group.CreateGroup()
    local fieldmonsters=Duel.GetFieldGroup(tp,LOCATION_MZONE,0)
    for tc in aux.Next(fieldmonsters) do
        local eq=tc:GetEquipGroup()
        if eq and #eq>0 then
            eqg:Merge(eq)
        end
    end

    -- Aplicar efectos temporales a las cartas equipadas (Aqua Nivel 3)
    for eqc in aux.Next(eqg) do
        if not eqc:IsImmuneToEffect(e) then
            local e1=Effect.CreateEffect(e:GetHandler())
            e1:SetType(EFFECT_TYPE_SINGLE)
            e1:SetCode(EFFECT_ADD_TYPE)
            e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
            e1:SetValue(TYPE_MONSTER)
            e1:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_CHAIN)
            eqc:RegisterEffect(e1)

            local e2=Effect.CreateEffect(e:GetHandler())
            e2:SetType(EFFECT_TYPE_SINGLE)
            e2:SetCode(EFFECT_CHANGE_RACE)
            e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
            e2:SetValue(RACE_AQUA)
            e2:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_CHAIN)
            eqc:RegisterEffect(e2)

            local e3=Effect.CreateEffect(e:GetHandler())
            e3:SetType(EFFECT_TYPE_SINGLE)
            e3:SetCode(EFFECT_CHANGE_LEVEL)
            e3:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
            e3:SetValue(3)
            e3:SetReset(RESET_EVENT+RESETS_STANDARD+RESET_CHAIN)
            eqc:RegisterEffect(e3)
        end
    end

    -- Combinar materiales normales + equipados
    local mg=mg1:Clone()
    mg:Merge(eqg)

    -- Buscar monstruos de fusión válidos
    local sg=Duel.GetMatchingGroup(s.fusfilter,tp,LOCATION_EXTRA,0,nil,e,tp,mg,chkf)
    if #sg==0 then return end

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local fc=sg:Select(tp,1,1,nil):GetFirst()
    if not fc then return end

    -- Si el monstruo seleccionado NO es Aqua, usar solo materiales normales
    if not fc:IsRace(RACE_AQUA) then
        mg=mg1
    end

    -- Seleccionar materiales de fusión
    local mat=Duel.SelectFusionMaterial(tp,fc,mg,nil,chkf)
    if not mat or #mat==0 then return end

    fc:SetMaterial(mat)
    Duel.SendtoGrave(mat,REASON_EFFECT+REASON_MATERIAL+REASON_FUSION)
    Duel.BreakEffect()
    Duel.SpecialSummon(fc,SUMMON_TYPE_FUSION,tp,tp,false,false,POS_FACEUP)
    fc:CompleteProcedure()
end

-- ============================================
-- EFECTO 2: Recuperar desde Cementerio
-- ============================================

function s.cfilter(c,tp)
    return c:IsType(TYPE_FUSION)
        and c:GetPreviousControler()==tp
        and c:GetPreviousLocation()==LOCATION_MZONE
        and c:IsPreviousPosition(POS_FACEUP)
        and (c:IsReason(REASON_BATTLE) or (c:IsReason(REASON_EFFECT) and c:GetReasonPlayer()~=tp))
end

function s.thcon(e,tp,eg,ep,ev,re,r,rp)
    return eg:IsExists(s.cfilter,1,nil,tp)
end

function s.thtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return e:GetHandler():IsAbleToHand() end
    Duel.SetOperationInfo(0,CATEGORY_TOHAND,e:GetHandler(),1,0,0)
end

function s.thop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if c:IsRelateToEffect(e) then
        Duel.SendtoHand(c,nil,REASON_EFFECT)
    end
end
