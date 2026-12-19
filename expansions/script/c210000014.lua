--Carcinoma Swampnemic
--Monstruo de Fusión de Efecto | AGUA | Aqua | Nivel 6 | ATK 3000 / DEF 3000
--1 Monstruo de Fusión Aqua + 1 Monstruo Aqua de Nivel 3
local s,id=GetID()

function s.initial_effect(c)
    --Fusion Summon
    c:EnableReviveLimit()
    Fusion.AddProcMix(c,true,false,
        s.matfilter1,
        s.matfilter2)

    --[[ Efecto 1: Si esta carta es Invocada por Fusión: puedes seleccionar 2 cartas
         en tu Cementerio y/o en el Campo de tu oponente; equípalas a esta carta.
         (Solo puedes usar este efecto de "Carcinoma Swampnemic" una vez por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_EQUIP)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    e1:SetProperty(EFFECT_FLAG_DELAY)
    e1:SetCode(EVENT_SPSUMMON_SUCCESS)
    e1:SetCountLimit(1,{id,1})
    e1:SetCondition(s.eqcon1)
    e1:SetTarget(s.eqtg1)
    e1:SetOperation(s.eqop1)
    c:RegisterEffect(e1)

    --[[ Efecto 2 (Rápido): Si tu oponente activa un efecto que añade cartas a su mano
         desde su Deck o Cementerio: puedes destruir 1 carta equipada a un monstruo que controles;
         niega la activación, y si lo haces, destruye esa carta. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_NEGATE+CATEGORY_DESTROY)
    e2:SetType(EFFECT_TYPE_QUICK_O)
    e2:SetCode(EVENT_CHAINING)
    e2:SetRange(LOCATION_MZONE)
    e2:SetCondition(s.negcon)
    e2:SetCost(s.negcost)
    e2:SetTarget(s.negtg)
    e2:SetOperation(s.negop)
    c:RegisterEffect(e2)

    --[[ Efecto 3: Si esta carta abandona el Campo en batalla o por efecto de una carta de tu oponente:
         puedes Invocar de Modo Especial 1 "Carcinoma Swampnemic" desde tu Deck Extra.
         (Esta invocación es tratada como una Invocación por Fusión.) ]]
    local e3=Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id,2))
    e3:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
    e3:SetProperty(EFFECT_FLAG_DELAY+EFFECT_FLAG_DAMAGE_STEP)
    e3:SetCode(EVENT_LEAVE_FIELD)
    e3:SetCountLimit(1,{id,0})
    e3:SetCondition(s.spcon)
    e3:SetTarget(s.sptg)
    e3:SetOperation(s.spop)
    c:RegisterEffect(e3)

    --[[ Efecto 4: Si esta carta está en tu Cementerio y todos los monstruos que controlas son Aqua
         (o no controlas monstruos): puedes seleccionar 1 Monstruo de Fusión Aqua en tu Cementerio,
         excepto "Carcinoma Swampnemic"; Invócalo de Modo Especial, y después destierra esta carta. ]]
    local e4=Effect.CreateEffect(c)
    e4:SetDescription(aux.Stringid(id,3))
    e4:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_REMOVE)
    e4:SetType(EFFECT_TYPE_IGNITION)
    e4:SetRange(LOCATION_GRAVE)
    e4:SetCountLimit(1,{id,0})
    e4:SetCondition(s.gycon)
    e4:SetTarget(s.gytg)
    e4:SetOperation(s.gyop)
    c:RegisterEffect(e4)
end

-- Material 1: Monstruo de Fusión tipo Aqua
function s.matfilter1(c,fc,sumtype,tp)
    return c:IsRace(RACE_AQUA,fc,sumtype,tp) and c:IsType(TYPE_FUSION,fc,sumtype,tp)
end

-- Material 2: Monstruo tipo Aqua de Nivel 3
function s.matfilter2(c,fc,sumtype,tp)
    return c:IsRace(RACE_AQUA,fc,sumtype,tp) and c:IsLevel(3)
end

-- ============================================
-- EFECTO 1: Equipar 2 cartas al ser Invocada por Fusión
-- ============================================

function s.eqcon1(e,tp,eg,ep,ev,re,r,rp)
    return e:GetHandler():IsSummonType(SUMMON_TYPE_FUSION)
end

function s.eqtg1(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        local g=Duel.GetFieldGroup(tp,LOCATION_GRAVE,0)
        g:Merge(Duel.GetFieldGroup(1-tp,LOCATION_ONFIELD,0))
        return #g>=2
    end
    Duel.SetOperationInfo(0,CATEGORY_EQUIP,nil,2,0,0)
end

function s.eqop1(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if not c:IsRelateToEffect(e) then return end

    local g=Duel.GetFieldGroup(tp,LOCATION_GRAVE,0)
    g:Merge(Duel.GetFieldGroup(1-tp,LOCATION_ONFIELD,0))
    if #g<2 then return end

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_EQUIP)
    local sg=g:Select(tp,2,2,nil)
    for eqc in aux.Next(sg) do
        if not eqc:IsImmuneToEffect(e) then
            Duel.Equip(tp,eqc,c,true)
            local e1=Effect.CreateEffect(c)
            e1:SetType(EFFECT_TYPE_SINGLE)
            e1:SetCode(EFFECT_EQUIP_LIMIT)
            e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
            e1:SetValue(s.eqlimit)
            e1:SetReset(RESET_EVENT+RESETS_STANDARD)
            eqc:RegisterEffect(e1)
        end
    end
end

function s.eqlimit(e,c)
    return e:GetOwner()==c
end

-- ============================================
-- EFECTO 2: Negar efecto de añadir a la mano destruyendo un equipo
-- ============================================

function s.negcon(e,tp,eg,ep,ev,re,r,rp)
    return rp==1-tp and re:IsHasCategory(CATEGORY_TOHAND)
end

function s.costfilter(c)
    return c:GetEquipTarget() and c:GetEquipTarget():IsControler(c:GetEquipTarget():GetControler())
        and c:IsDestructable()
end

function s.negcost(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.IsExistingMatchingCard(s.costfilter,tp,LOCATION_SZONE,0,1,nil)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_DESTROY)
    local g=Duel.SelectMatchingCard(tp,s.costfilter,tp,LOCATION_SZONE,0,1,1,nil)
    Duel.Destroy(g,REASON_COST)
end

function s.negtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
    if re:GetHandler():IsDestructable() and re:GetHandler():IsRelateToEffect(re) then
        Duel.SetOperationInfo(0,CATEGORY_DESTROY,eg,1,0,0)
    end
end

function s.negop(e,tp,eg,ep,ev,re,r,rp)
    if Duel.NegateActivation(ev) and re:GetHandler():IsRelateToEffect(re) then
        Duel.Destroy(eg,REASON_EFFECT)
    end
end

-- ============================================
-- EFECTO 3: Invocar desde Extra al dejar el campo
-- ============================================

function s.spcon(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    return c:IsPreviousPosition(POS_FACEUP)
        and (c:IsReason(REASON_BATTLE) or (c:IsReason(REASON_EFFECT) and c:GetReasonPlayer()==1-tp))
end

function s.spfilter(c,e,tp)
    return c:IsCode(id) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_FUSION,tp,false,false)
end

function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.GetLocationCountFromEx(tp,tp,nil,e:GetHandler())>0
           and Duel.IsExistingMatchingCard(s.spfilter,tp,LOCATION_EXTRA,0,1,nil,e,tp)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end

function s.spop(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetLocationCountFromEx(tp,tp,nil,e:GetHandler())<=0 then return end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local g=Duel.SelectMatchingCard(tp,s.spfilter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp)
    if #g>0 then
        local tc=g:GetFirst()
        Duel.SpecialSummon(tc,SUMMON_TYPE_FUSION,tp,tp,false,false,POS_FACEUP)
        tc:CompleteProcedure()
    end
end

-- ============================================
-- EFECTO 4: Invocar Fusion Aqua desde GY (excepto esta carta) y banish
-- ============================================

function s.aquaonlycheck(tp)
    local g=Duel.GetFieldGroup(tp,LOCATION_MZONE,0)
    if #g==0 then return true end
    return g:FilterCount(Card.IsRace,nil,RACE_AQUA)==#g
end

function s.gycon(e,tp,eg,ep,ev,re,r,rp)
    return s.aquaonlycheck(tp)
end

-- Filter: Aqua Fusion en GY, excepto "Carcinoma Swampnemic"
function s.gyfilter(c,e,tp)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION) and not c:IsCode(id)
        and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end

function s.gytg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_GRAVE) and chkc:IsControler(tp) and s.gyfilter(chkc,e,tp) end
    if chk==0 then
        return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
           and Duel.IsExistingTarget(s.gyfilter,tp,LOCATION_GRAVE,0,1,nil,e,tp)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local g=Duel.SelectTarget(tp,s.gyfilter,tp,LOCATION_GRAVE,0,1,1,nil,e,tp)
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,g,1,0,0)
    Duel.SetOperationInfo(0,CATEGORY_REMOVE,e:GetHandler(),1,0,0)
end

function s.gyop(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetLocationCount(tp,LOCATION_MZONE)<=0 then return end
    local tc=Duel.GetFirstTarget()
    local c=e:GetHandler()
    if tc and tc:IsRelateToEffect(e) then
        if Duel.SpecialSummon(tc,0,tp,tp,false,false,POS_FACEUP)>0 then
            if c:IsRelateToEffect(e) then
                Duel.Remove(c,POS_FACEUP,REASON_EFFECT)
            end
        end
    end
end
